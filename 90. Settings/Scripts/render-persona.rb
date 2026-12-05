#!/usr/bin/env ruby
# frozen_string_literal: true

# Persona-only, stdout-only renderer (macOS Ruby 2.6 stdlib).
# Grammar: leading YAML mapping; single-line, nonnested {tokens}, names stripped.
# Frontmatter tokens must be inside double-quoted VALUE scalars. Body replacement
# is literal; no Markdown, source-evidence, or persona-knowledge claims are tested.
# Bindings cannot reintroduce original tokens. No recursive substitution or writes.
require 'json'
require 'psych'
require 'date'
require 'optparse'

class InvalidInput < StandardError; end
class UniqueObject < Hash
  def []=(key, value)
    raise InvalidInput, "duplicate JSON key: #{key}" if key?(key)
    super
  end
end

TOKEN = /\{([^{}\r\n]+)\}/
DATE_FIELDS = %w[date positionDate quoteDate timelineDate accumulatedDate].freeze
REQUIRED = ['type', 'aliases', 'description', 'author', 'date created', 'date modified', 'tags', 'model', 'effort', 'personaOf', 'personaDomains', 'source'].freeze
GATES = { 'type' => 'persona', 'personaMaturity' => 'seed', 'confidence' => 'low',
          'layer' => 'personas', 'explored' => false, 'claimType' => 'interpretive',
          'evidenceScope' => 'single-source', 'verificationStatus' => 'unverified' }.freeze

def demand(condition, message)
  raise InvalidInput, message unless condition
end

def read_utf8(path)
  value = File.binread(path).force_encoding(Encoding::UTF_8)
  demand(value.valid_encoding?, 'input is not valid UTF-8')
  value
end

def frontmatter(text)
  match = /\A---\r?\n(.*?)^---[ \t]*(?:\r?\n|\z)/m.match(text)
  demand(match, 'template/rendered document needs closed leading YAML frontmatter')
  match
end

def inspect_yaml(yaml)
  stream = Psych.parse_stream(yaml)
  demand(stream.children.length == 1 && stream.children[0].root.is_a?(Psych::Nodes::Mapping), 'frontmatter must be one YAML mapping')
  quoted_values = []
  visit = lambda do |node, value_position|
    demand(!node.is_a?(Psych::Nodes::Alias), 'YAML aliases are not supported')
    demand(!node.respond_to?(:anchor) || node.anchor.nil?, 'YAML anchors are not supported')
    demand(!node.respond_to?(:tag) || node.tag.nil?, 'explicit YAML tags are not supported')
    if node.is_a?(Psych::Nodes::Mapping)
      keys = []
      node.children.each_slice(2) do |key, value|
        demand(key.is_a?(Psych::Nodes::Scalar), 'YAML mapping keys must be scalars')
        demand(key.value != '<<' && !keys.include?(key.value), 'duplicate/merge YAML key: ' + key.value)
        keys << key.value
        visit.call(key, false)
        visit.call(value, true)
      end
    elsif node.is_a?(Psych::Nodes::Sequence)
      node.children.each { |child| visit.call(child, true) }
    elsif value_position && node.is_a?(Psych::Nodes::Scalar) && node.style == Psych::Nodes::Scalar::DOUBLE_QUOTED
      quoted_values << node
    end
  end
  visit.call(stream.children[0].root, true)
  data = Psych.safe_load(yaml, permitted_classes: [], permitted_symbols: [], aliases: false)
  [data, quoted_values]
end

def validate_shape(data)
  demand((REQUIRED - data.keys).empty?, 'missing required frontmatter fields')
  GATES.each { |key, value| demand(data[key] == value, 'fixed Persona gate changed: ' + key) }
  %w[aliases author tags personaDomains source].each do |key|
    demand(data[key].is_a?(Array) && !data[key].empty? && data[key].all? { |v| v.is_a?(String) && !v.strip.empty? }, key + ' must be a nonempty string array')
  end
  %w[description model effort personaOf].each do |key|
    demand(data[key].is_a?(String) && !data[key].strip.empty?, key + ' must be a nonempty string')
  end
  demand(data['tags'].include?('persona'), 'fixed persona tag missing')
end

def validate_day(value, field)
  demand(value.is_a?(String) && /\A\d{4}-\d{2}-\d{2}\z/.match?(value), field + ' must be YYYY-MM-DD')
  begin
    parsed = Date.iso8601(value, Date::GREGORIAN)
    demand(parsed.year.positive? && parsed.iso8601 == value, field + ' is not a canonical calendar date')
  rescue ArgumentError
    raise InvalidInput, field + ' is not a valid calendar date'
  end
end

def template_contract(template)
  fm = frontmatter(template)
  data, quoted_values = inspect_yaml(fm[1])
  validate_shape(data)
  remainder = template.gsub(TOKEN, '')
  demand(!remainder.include?('{') && !remainder.include?('}'), 'malformed or nested template token')
  fields = template.scan(TOKEN).flatten.map(&:strip).uniq.sort
  demand(!fields.empty? && !fields.include?(''), 'empty template field name/list')
  line_offsets, offset = [], 0
  fm[1].each_line { |line| line_offsets << offset; offset += line.length }
  template.to_enum(:scan, TOKEN).each do
    match = Regexp.last_match
    next unless match.begin(0) < fm.end(1)
    start, finish = match.begin(0) - fm.begin(1), match.end(0) - fm.begin(1)
    safe = quoted_values.any? do |node|
      node_start = line_offsets.fetch(node.start_line) + node.start_column
      node_end = line_offsets.fetch(node.end_line) + node.end_column
      start > node_start && finish < node_end
    end
    demand(safe, 'frontmatter token is not inside a double-quoted value scalar')
  end
  [fields, fm.end(1)]
end

def validate_bindings(bindings, fields)
  demand(bindings.is_a?(Hash), 'bindings must be a JSON object')
  missing, extra = fields - bindings.keys, bindings.keys - fields
  demand(missing.empty? && extra.empty?, "binding keys differ; missing=#{missing.to_json}; extra=#{extra.to_json}")
  bindings.each do |key, value|
    demand(value.is_a?(String) && !value.strip.empty?, 'binding must be a nonempty string: ' + key)
    nested = value.scan(TOKEN).flatten.any? { |name| fields.include?(name.strip) }
    demand(!nested, 'binding reintroduces an original token: ' + key)
    validate_day(value, key) if DATE_FIELDS.include?(key)
  end
end

def render(template, bindings, fields, fm_end)
  output = template.gsub(TOKEN) do
    match = Regexp.last_match
    value = bindings.fetch(match[1].strip)
    if match.begin(0) < fm_end
      # JSON string fragments are YAML double-quoted escapes; also protect YAML's
      # additional Unicode line-break characters from whitespace folding.
      JSON.generate(value)[1...-1].gsub(/[\u0085\u2028\u2029]/) { |c| '\\u%04x' % c.ord }
    else
      value
    end
  end
  demand(output.scan(TOKEN).flatten.none? { |name| fields.include?(name.strip) }, 'unresolved original token in rendered document')
  data, = inspect_yaml(frontmatter(output)[1])
  validate_shape(data)
  ['date created', 'date modified'].each { |key| validate_day(data[key], key) }
  output
end

options = { template: File.expand_path('../Templates/Template_Persona.md', __dir__) }
parser = OptionParser.new do |opts|
  opts.banner = 'Usage: ruby render-persona.rb (--list-fields | --bindings PATH) [--template PATH]'
  opts.on('--list-fields', 'Print normalized field names as a JSON array') { options[:list] = true }
  opts.on('--bindings PATH', 'Exact JSON object of nonempty string bindings') { |path| options[:bindings] = path }
  opts.on('--template PATH', 'Use an explicit frozen Persona template') { |path| options[:template] = path }
  opts.on('-h', '--help') { puts opts; exit 0 }
end

begin
  parser.parse!(ARGV)
  unless ARGV.empty? && (!!options[:list] ^ !!options[:bindings])
    raise OptionParser::InvalidArgument, 'choose exactly one of --list-fields or --bindings PATH; no positional arguments'
  end
  template = read_utf8(options[:template])
  fields, fm_end = template_contract(template)
  if options[:list]
    output = JSON.generate(fields) + "\n"
  else
    bindings = JSON.parse(read_utf8(options[:bindings]), object_class: UniqueObject, create_additions: false)
    validate_bindings(bindings, fields)
    output = render(template, bindings, fields, fm_end)
  end
  STDOUT.write(output)
rescue OptionParser::ParseError, SystemCallError, IOError => error
  warn 'ERROR: Persona renderer input/IO: ' + error.message
  exit 2
rescue InvalidInput, JSON::ParserError, Psych::Exception => error
  warn 'ERROR: Persona renderer validation: ' + error.message
  exit 1
end
