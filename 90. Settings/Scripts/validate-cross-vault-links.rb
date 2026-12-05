#!/usr/bin/env ruby
# Read-only mainVaultRelated validation for Wiki-vault notes only.
# Checks this cross-vault contract, not the complete Wiki content schema.
# No discovery, note writes, or app actions.
# Usage: ruby SCRIPT --main-vault MAIN_ROOT -- FILE.md [FILE.md ...]
# Exit 0: applicable URIs pass, or absent/empty fields only; 1: invalid/legacy
# entries; 2: CLI, source-file, or frontmatter parse failure. Legacy is not verified.
require 'json'
require 'psych'
require 'uri'

class CrossVaultValidator
  FIELD = 'mainVaultRelated'.freeze
  MD_LINK = /\A\[(?:\\.|[^\]\\])*\]\(([^()\s]+)\)\z/.freeze

  def initialize(root, vault_name)
    @root = root
    @vault_name = vault_name
  end

  def finding(result, severity, code, message, extra = {})
    result[:findings] << { severity: severity, code: code, field: FIELD, message: message }.merge(extra)
  end

  def scalar_value(node)
    # Deserialize only this scalar, never unrelated frontmatter object values.
    document = Psych::Nodes::Document.new
    document.children << node
    stream = Psych::Nodes::Stream.new
    stream.children << document
    Psych.safe_load(stream.to_yaml, permitted_classes: [], permitted_symbols: [], aliases: false)
  end

  def header_from(path)
    File.open(path, 'rb') do |io|
      first = io.gets
      first = first.sub(/\A\xEF\xBB\xBF/n, '') if first
      return [nil, 'frontmatter_missing'] unless first && first.match?(/\A---[ \t]*(?:\r?\n)?\z/n)
      lines = []
      io.each_line do |line|
        return [lines.join.force_encoding(Encoding::UTF_8), nil] if line.match?(/\A---[ \t]*(?:\r?\n)?\z/n)
        lines << line
      end
      [nil, 'frontmatter_unclosed']
    end
  end

  def check_file(input)
    result = { path: input, status: 'error', fieldPresent: false,
               uriValidationComplete: false, links: [], findings: [] }
    begin
      path = File.absolute_path(input)
      result[:path] = path
      unless File.extname(path).downcase == '.md' && File.file?(path)
        finding(result, 'error', 'read_error', 'Input must be one explicitly named, readable Markdown file.')
        return result
      end
      header, header_error = header_from(path)
      if header_error
        finding(result, 'error', header_error, 'Input needs a leading YAML block closed with --- before its body.')
        return result
      end
      unless header.valid_encoding?
        finding(result, 'error', 'yaml_syntax', 'Frontmatter is not valid UTF-8.')
        return result
      end
      stream = Psych.parse_stream(header, filename: path)
      mapping = stream.children.length == 1 ? stream.children.first.root : nil
      unless mapping.is_a?(Psych::Nodes::Mapping) && [nil, 'tag:yaml.org,2002:map'].include?(mapping.tag)
        finding(result, 'error', 'yaml_mapping', 'Leading YAML must contain one mapping.')
        return result
      end
      keys = {}
      value = nil
      mapping.children.each_slice(2) do |key_node, value_node|
        key = key_node.is_a?(Psych::Nodes::Scalar) ? scalar_value(key_node) : nil
        unless key.is_a?(String)
          finding(result, 'error', 'yaml_mapping', 'Frontmatter keys must be strings.', line: key_node.start_line + 2)
          return result
        end
        if keys.key?(key)
          finding(result, 'error', 'duplicate_key', 'Duplicate frontmatter key.', line: key_node.start_line + 2)
        end
        keys[key] = true
        if key == '<<'
          finding(result, 'error', 'unsupported_yaml_feature', 'YAML merge keys cannot supply hidden cross-vault fields.', line: key_node.start_line + 2)
        end
        if key == 'wikiVaultRelated'
          finding(result, 'error', 'wrong_field', 'Wiki notes use mainVaultRelated; wikiVaultRelated belongs to main-vault notes.', field: key, line: key_node.start_line + 2)
        end
        if key == FIELD
          result[:fieldPresent] = true
          value = value_node
        end
      end
      if result[:findings].any? { |row| row[:severity] == 'error' }
        result[:status] = 'fail'
        return result
      end
      unless result[:fieldPresent]
        result[:status] = 'absent'
        return result
      end
      unless value.is_a?(Psych::Nodes::Sequence) && [nil, 'tag:yaml.org,2002:seq'].include?(value.tag)
        finding(result, 'error', 'field_type', 'mainVaultRelated must be an array; null and scalar values are not arrays.', line: value.start_line + 2)
        result[:status] = 'fail'
        return result
      end
      if value.children.empty?
        result[:status] = 'empty'
        return result
      end
      value.children.each_with_index do |node, index|
        item = { index: index + 1, status: 'fail', verified: false }
        result[:links] << item
        location = { index: index + 1, line: node.start_line + 2 }
        begin
          text = node.is_a?(Psych::Nodes::Scalar) ? scalar_value(node) : nil
          unless text.is_a?(String)
            finding(result, 'error', 'item_type', 'Each mainVaultRelated item must be a string.', location)
            next
          end
          if text.strip.empty?
            finding(result, 'error', 'empty_item', 'Cross-vault item is empty.', location)
            next
          end
          check_link(text.strip, item, result, location)
        rescue Psych::Exception
          finding(result, 'error', 'item_type', 'Cross-vault items cannot use aliases or non-string YAML tags.', location)
        end
      end
      result[:status] = if result[:findings].any? { |row| row[:severity] == 'error' }
                          'fail'
                        elsif result[:links].any? { |item| item[:status] == 'legacy' }
                          'legacy'
                        else
                          'pass'
                        end
      result[:uriValidationComplete] = result[:status] == 'pass'
      result
    rescue Psych::SyntaxError
      finding(result, 'error', 'yaml_syntax', 'Leading YAML cannot be parsed.')
      result
    rescue Psych::Exception
      finding(result, 'error', 'yaml_mapping', 'Leading YAML keys must be plain string properties.')
      result
    rescue SystemCallError, IOError, ArgumentError
      finding(result, 'error', 'read_error', 'Could not read the explicitly named Markdown file.')
      result
    end
  end

  def check_link(text, item, result, location)
    match = MD_LINK.match(text)
    if match
      url = match[1]
    elsif text.match?(/\A[a-z][a-z0-9+.-]*:/i)
      url = text
    elsif text.include?('://') || text.match?(/obsidian:/i)
      finding(result, 'error', 'invalid_link', 'Malformed link; expected a URI or one Markdown link.', location)
      return
    else
      item[:status] = 'legacy'
      finding(result, 'warning', 'legacy_text', 'Legacy text reference was preserved but no URI target was verified.', location)
      return
    end

    if url.match?(/%(?![0-9a-f]{2})/i) || url.match?(/[\x00-\x20\x7f]/)
      finding(result, 'error', 'invalid_uri', 'URI has malformed percent encoding or unencoded whitespace/control characters.', location)
      return
    end
    uri = URI.parse(url)
    unless uri.scheme && uri.scheme.downcase == 'obsidian'
      finding(result, 'error', 'wrong_scheme', 'Cross-vault links require the obsidian scheme.', location)
      return
    end
    action = uri.host.to_s.downcase
    unless ['advanced-uri', 'open'].include?(action)
      finding(result, 'error', 'unsupported_action', 'Supported actions are advanced-uri and open.', location)
      return
    end
    item[:action] = action
    unless uri.userinfo.nil? && uri.port.nil? && uri.path.to_s.empty? && uri.fragment.nil? && uri.query
      finding(result, 'error', 'invalid_uri', 'URI must use a query-only note reference without credentials, port, path, or fragment.', location)
      return
    end
    parameters = {}
    uri.query.split('&', -1).each do |pair|
      key, encoded = pair.split('=', 2)
      unless encoded
        finding(result, 'error', 'wrong_parameter', 'Every query parameter needs a key and value.', location)
        return
      end
      key = URI.decode_www_form_component(key, Encoding::UTF_8)
      decoded = URI.decode_www_form_component(encoded, Encoding::UTF_8)
      unless key.valid_encoding? && decoded.valid_encoding?
        finding(result, 'error', 'invalid_uri', 'Query parameters must decode to valid UTF-8.', location)
        return
      end
      if parameters.key?(key)
        finding(result, 'error', 'duplicate_parameter', 'Duplicate query parameter.', location)
        return
      end
      parameters[key] = decoded
    end
    target_key = action == 'advanced-uri' ? 'filepath' : 'file'
    unless parameters.keys.sort == ['vault', target_key].sort
      finding(result, 'error', 'wrong_parameter', 'URI needs only vault and the path key for its action.', location)
      return
    end
    unless parameters['vault'] == @vault_name
      finding(result, 'error', 'wrong_vault', 'URI vault must equal the --main-vault directory name.', location)
      return
    end
    target = parameters[target_key]
    if target.strip.empty?
      finding(result, 'error', 'empty_target', 'URI target is empty.', location)
      return
    end
    if target.match?(/[\x00-\x1f\x7f]/)
      finding(result, 'error', 'invalid_uri', 'Decoded target contains control characters.', location)
      return
    end
    unless action == 'open' || target.end_with?('.md')
      finding(result, 'error', 'target_extension', 'advanced-uri filepath must include the .md extension.', location)
      return
    end
    relative = target.end_with?('.md') ? target : target + '.md'
    candidate = File.absolute_path(relative, @root)
    unless !relative.start_with?('/') && candidate.start_with?(@root + File::SEPARATOR)
      finding(result, 'error', 'path_escape', 'Target must be relative to and contained within the main vault.', location)
      return
    end
    unless File.exist?(candidate)
      finding(result, 'error', 'target_missing', 'Target does not exist.', location)
      return
    end
    physical = File.realpath(candidate)
    unless physical.start_with?(@root + File::SEPARATOR)
      finding(result, 'error', 'path_escape', 'Target symlink resolves outside the main vault.', location)
      return
    end
    unless File.file?(physical)
      finding(result, 'error', 'target_not_file', 'Target is not a regular file.', location)
      return
    end
    item[:targetPath] = physical
    item[:status] = 'pass'
    item[:verified] = true
  rescue URI::InvalidURIError, ArgumentError
    finding(result, 'error', 'invalid_uri', 'URI could not be parsed or decoded.', location)
  rescue SystemCallError, IOError
    finding(result, 'error', 'target_missing', 'Target could not be resolved as a readable filesystem path.', location)
  end
end

report = { schemaVersion: 1, status: 'error', files: [], findings: [] }
begin
  unless ARGV.length >= 4 && ARGV[0] == '--main-vault' && ARGV[2] == '--' && !ARGV[1].empty?
    raise ArgumentError, 'Usage: ruby SCRIPT --main-vault MAIN_ROOT -- FILE.md [FILE.md ...]'
  end
  logical_root = File.absolute_path(ARGV[1])
  unless File.directory?(logical_root)
    report[:findings] << { severity: 'error', code: 'main_vault_error', message: '--main-vault must name an existing directory.' }
  else
    root = File.realpath(logical_root)
    vault_name = File.basename(logical_root)
    report[:mainVault] = { root: root, name: vault_name }
    validator = CrossVaultValidator.new(root, vault_name)
    report[:files] = ARGV.drop(3).map { |input| validator.check_file(input) }
    report[:files].each do |file|
      file[:findings].each { |row| report[:findings] << { file: file[:path] }.merge(row) }
    end
  end
rescue ArgumentError
  report[:findings] << { severity: 'error', code: 'usage', message: 'Usage: ruby SCRIPT --main-vault MAIN_ROOT -- FILE.md [FILE.md ...]' }
rescue SystemCallError, IOError
  report[:findings] << { severity: 'error', code: 'main_vault_error', message: '--main-vault could not be resolved.' }
end

files = report[:files]
error_count = report[:findings].count { |row| row[:severity] == 'error' }
warning_count = report[:findings].count { |row| row[:severity] == 'warning' }
legacy_count = files.sum { |file| file[:links].count { |item| item[:status] == 'legacy' } }
uri_passed = files.sum { |file| file[:links].count { |item| item[:verified] } }
exit_code = if files.empty? || files.any? { |file| file[:status] == 'error' }
              2
            elsif error_count > 0 || legacy_count > 0
              1
            else
              0
            end
report[:status] = if exit_code == 2
                    'error'
                  elsif error_count > 0
                    'fail'
                  elsif legacy_count > 0
                    'legacy'
                  elsif uri_passed == 0
                    'not_applicable'
                  else
                    'pass'
                  end
report[:summary] = { inputFiles: files.length, uriPassed: uri_passed, legacyItems: legacy_count,
                     errorCount: error_count, warningCount: warning_count, exitCode: exit_code }
puts JSON.generate(report)
exit exit_code
