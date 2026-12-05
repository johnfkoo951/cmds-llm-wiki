#!/usr/bin/env bash
# PostToolUse coordinator for Claude Code and Codex (bash 3.2 compatible).
# Order: 1) validate every touched Raw Source, 2) run the parity check when the
# vault ships one, 3) queue a single qmd reindex.
#
# Payload shapes read from stdin:
#   Claude Code  tool_input.file_path
#   Codex        tool_input.command holding an apply_patch body
#                (*** Add File: / *** Update File: / *** Delete File: / *** Move to:)
# Unknown payloads and a missing JSON parser exit 0 without output.
# Windows: runs under Git Bash; C:\... paths are converted with cygpath.

set -euo pipefail

# The external `pwd -P` returns the on-disk spelling of a path, so a vault path typed
# in another Unicode normalization form (Korean folder names on macOS) still matches.
# The bash builtin is the fallback when no external pwd is on PATH.
physical_pwd() { env pwd -P 2>/dev/null || pwd -P; }
HOOK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && physical_pwd)"

# The vault root is the nearest parent folder that holds .obsidian.
VAULT="$HOOK_DIR"
while [ "$VAULT" != "/" ] && [ ! -d "$VAULT/.obsidian" ]; do
	VAULT="$(dirname "$VAULT")"
done
[ -d "$VAULT/.obsidian" ] || exit 0

# JSON parser: jq, else a python that really runs, else perl with JSON::PP.
# (On Windows the Microsoft Store alias answers `command -v python3` but cannot run code.)
JSON_TOOL=""
if command -v jq >/dev/null 2>&1; then
	JSON_TOOL=jq
else
	for candidate in python3 python; do
		if command -v "$candidate" >/dev/null 2>&1 \
			&& "$candidate" -c 'import json, sys; sys.exit(0 if sys.version_info[0] >= 3 else 1)' >/dev/null 2>&1; then
			JSON_TOOL="$candidate"
			break
		fi
	done
	if [ -z "$JSON_TOOL" ] && command -v perl >/dev/null 2>&1 && perl -MJSON::PP -e 1 >/dev/null 2>&1; then
		JSON_TOOL=perl
	fi
fi
[ -n "$JSON_TOOL" ] || exit 0

# Print the string stored at dotted key $2 of JSON document $1, or nothing.
json_field() {
	if [ "$JSON_TOOL" = jq ]; then
		printf '%s' "$1" | jq -r --arg k "$2" 'getpath($k | split(".")) // empty | strings' 2>/dev/null || true
	elif [ "$JSON_TOOL" = perl ]; then
		printf '%s' "$1" | perl -MJSON::PP -e '
my $doc = eval { JSON::PP->new->utf8->decode(do { local $/; <STDIN> }) };
exit 0 unless ref $doc eq "HASH";
my $value = $doc;
for my $key (split /\./, $ARGV[0]) { $value = (ref $value eq "HASH") ? $value->{$key} : undef; }
if (defined $value && !ref $value) { binmode STDOUT, ":utf8"; print $value; }
' "$2" 2>/dev/null || true
	else
		# Bytes in, bytes out: the Windows console code page must not touch UTF-8 paths.
		printf '%s' "$1" | "$JSON_TOOL" -c '
import json, sys
try:
    value = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    for key in sys.argv[1].split("."):
        value = value.get(key) if isinstance(value, dict) else None
    if isinstance(value, str):
        sys.stdout.buffer.write(value.encode("utf-8"))
except Exception:
    pass
' "$2" 2>/dev/null || true
	fi
}

# Git Bash on Windows: turn C:\dir\file into /c/dir/file. A no-op elsewhere.
to_posix() {
	if command -v cygpath >/dev/null 2>&1; then
		cygpath -u -- "$1" 2>/dev/null || printf '%s' "$1"
	else
		printf '%s' "$1"
	fi
}

PAYLOAD="$(cat 2>/dev/null || true)"
[ -n "$PAYLOAD" ] || exit 0

CWD="$(json_field "$PAYLOAD" cwd)"
[ -n "$CWD" ] || CWD="$(physical_pwd)"
CWD="$(to_posix "$CWD")"

paths=()
path_count=0
file_path="$(json_field "$PAYLOAD" tool_input.file_path)"
if [ -n "$file_path" ]; then
	paths+=("$file_path")
	path_count=$((path_count + 1))
fi

patch_text="$(json_field "$PAYLOAD" tool_input.command)"
if [ -n "$patch_text" ]; then
	while IFS= read -r line; do
		if [ -n "$line" ]; then
			paths+=("$line")
			path_count=$((path_count + 1))
		fi
	done < <(printf '%s\n' "$patch_text" | tr -d '\r' | sed -nE \
		-e 's/^\*\*\* (Add|Update|Delete) File: //p' \
		-e 's/^\*\*\* Move to: //p')
fi

[ "$path_count" -gt 0 ] || exit 0

# Resolve relative paths against the payload cwd and canonicalize the parent
# folder, so symlinked dotfolders and `..` segments compare against the vault root.
normalized=()
normalized_count=0
for path in "${paths[@]}"; do
	path="$(to_posix "$path")"
	case "$path" in
		/*) candidate="$path" ;;
		*) candidate="$CWD/$path" ;;
	esac
	parent="$(dirname "$candidate")"
	base="$(basename "$candidate")"
	if physical_parent="$(cd "$parent" 2>/dev/null && physical_pwd)"; then
		candidate="${physical_parent%/}/$base"
	fi

	duplicate=false
	if [ "$normalized_count" -gt 0 ]; then
		for existing in "${normalized[@]}"; do
			if [ "$existing" = "$candidate" ]; then
				duplicate=true
				break
			fi
		done
	fi
	if ! $duplicate; then
		normalized+=("$candidate")
		normalized_count=$((normalized_count + 1))
	fi
done

# Pass 1: validate every touched path and report all Raw Source failures together.
validation_failed=false
if [ -f "$HOOK_DIR/validate-raw-source.sh" ]; then
	for path in "${normalized[@]}"; do
		if ! bash "$HOOK_DIR/validate-raw-source.sh" "$path"; then
			validation_failed=true
		fi
	done
fi
$validation_failed && exit 2

# Pass 2: optional parity check. Runs only when the vault has an executable
# checker and a schema or harness file was touched. The starter kit ships none.
parity_checker="$VAULT/90. Settings/Scripts/check-harness-parity.sh"
if [ -x "$parity_checker" ]; then
	parity_required=false
	for path in "${normalized[@]}"; do
		case "$path" in
			"$VAULT"/AGENTS.md|"$VAULT"/CLAUDE.md|\
			"$VAULT"/.claude/settings.json|"$VAULT"/.codex/hooks.json|"$VAULT"/.codex/config.toml|\
			"$VAULT"/90.\ Settings/Scripts/check-harness-parity.sh|\
			"$VAULT"/90.\ Settings/94.\ Agent\ Settings/claude/commands/*.md|\
			"$VAULT"/90.\ Settings/94.\ Agent\ Settings/codex/commands/*.md|\
			"$VAULT"/90.\ Settings/94.\ Agent\ Settings/claude/hooks/*.sh|\
			"$VAULT"/90.\ Settings/94.\ Agent\ Settings/codex/hooks/*.sh|\
			"$VAULT"/90.\ Settings/94.\ Agent\ Settings/agents/skills/*/SKILL.md)
				parity_required=true
				break
				;;
		esac
	done
	if $parity_required && ! "$parity_checker"; then
		printf '[post-write] BLOCKING: schema/harness parity check failed.\n' >&2
		exit 2
	fi
fi

# Pass 3: one hook event queues at most one reindex, even for a multi-file patch.
# The Inbox is pre-ingest staging and is not indexed.
reindex_path=""
for path in "${normalized[@]}"; do
	case "$path" in
		"$VAULT"/00.\ Inbox/*) ;;
		"$VAULT"/*.md)
			reindex_path="$path"
			break
			;;
	esac
done

[ -n "$reindex_path" ] || exit 0
[ -f "$HOOK_DIR/qmd-reindex.sh" ] || exit 0
bash "$HOOK_DIR/qmd-reindex.sh" "$reindex_path" || true
exit 0
