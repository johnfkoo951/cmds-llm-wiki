#!/usr/bin/env bash
# Validates that a Raw Source keeps a verbatim `## Original Content` section.
#
# post-write.sh calls this with the touched path as $1. When wired directly as a
# PostToolUse hook it reads the JSON payload on stdin (tool_input.file_path).
# Exits 2 (blocking) when a file under `10. Raw Sources/` lacks the section or
# its body, so the active agent has to fix it before proceeding.

set -e

FILE_PATH="${1:-}"
if [ -z "$FILE_PATH" ]; then
  INPUT=$(cat 2>/dev/null || true)
  if command -v jq >/dev/null 2>&1; then
    FILE_PATH=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // empty | strings' 2>/dev/null || true)
  elif command -v python3 >/dev/null 2>&1; then
    FILE_PATH=$(printf '%s' "$INPUT" | python3 -c 'import sys, json
try:
    value = json.load(sys.stdin).get("tool_input", {}).get("file_path", "")
    sys.stdout.write(value if isinstance(value, str) else "")
except Exception:
    pass' 2>/dev/null || true)
  fi
fi

# Exit quietly if there is no path to check
[ -z "$FILE_PATH" ] && exit 0

# Only check files under `10. Raw Sources/`
if [[ "$FILE_PATH" != *"10. Raw Sources/"* ]]; then
  exit 0
fi

# Skip non-markdown files and .gitkeep
if [[ "$FILE_PATH" != *.md ]] || [[ "$FILE_PATH" == *".gitkeep" ]]; then
  exit 0
fi

# File must exist to validate
if [ ! -f "$FILE_PATH" ]; then
  exit 0
fi

# Check 1: presence of `## Original Content` section
if ! grep -q "^## Original Content" "$FILE_PATH"; then
  cat >&2 <<EOF
[validate-raw-source] BLOCKING: Raw Source is missing the \`## Original Content\` section.

File: $FILE_PATH

Rule (CLAUDE.md / AGENTS.md, ingest operation): every Raw Source MUST contain a \`## Original Content\`
section with the verbatim article body — including embedded images (\`![alt](url)\`),
YouTube/video URLs, customer quotes, citations, and code blocks.

Summaries (Core Thesis / Key Takeaways / Key Arguments) belong in the upper sections,
not as a replacement. Raw Sources are the immutable source-of-truth layer.

Fix: append the verbatim article body under a new \`## Original Content\` heading.
If the inbox file is still available, use that. If deleted, retrieve from git:
  git log --all --oneline -- "00. Inbox/..."
  git show <commit>:"<inbox path>" > /tmp/body.md
Then copy the body (excluding Web Clipper frontmatter/preambles) into the raw source.

This hook exists because LLMs can silently summarize Raw Sources into a "Key Takeaways"
layer and lose the verbatim body. The whole point of the 3-Layer Architecture is that
Raw Sources stay immutable — summaries belong in Wiki pages.
EOF
  exit 2
fi

# Book Ingest chapter stubs (`status: stub`) keep the heading above but may hold
# a placeholder body until the chapter is read and promoted, so they skip Check 2.
IS_STUB=$(awk 'NR==1 && $0=="---"{fm=1; next} fm && $0=="---"{exit} fm && $0 ~ /^status:[[:space:]]*stub([[:space:]]|$)/{print "yes"; exit}' "$FILE_PATH")
if [ "$IS_STUB" = "yes" ]; then
  exit 0
fi

# Check 2: Original Content section must have a substantive body
# (20+ non-empty lines, or 2000+ characters for bodies pasted with few newlines).
# Count to EOF or a trailing `## Metadata` section only — verbatim bodies legitimately
# preserve the source article's own H2 headings, so stopping at any `## ` undercounts
# real raw sources and false-blocks later edits.
BODY_LINE_COUNT=$(awk '/^## Original Content/{found=1; next} /^## Metadata/{if(found) exit} found && NF>0 {count++} END{print count+0}' "$FILE_PATH")

BODY_CHAR_COUNT=$(awk '/^## Original Content/{found=1; next} /^## Metadata/{if(found) exit} found {n+=length($0)} END{print n+0}' "$FILE_PATH")

if [ "$BODY_LINE_COUNT" -lt 20 ] && [ "$BODY_CHAR_COUNT" -lt 2000 ]; then
  cat >&2 <<EOF
[validate-raw-source] BLOCKING: \`## Original Content\` section has only $BODY_LINE_COUNT non-empty lines and $BODY_CHAR_COUNT characters — likely just headers/placeholder.

File: $FILE_PATH

Rule: Original Content must be the verbatim article body, not a stub.
For normal articles, expect 50+ lines. For short clippings (X threads etc.), at least the full thread.

A body with few newlines still passes if it carries 2000+ characters of verbatim text.

Fix: replace the stub with the actual verbatim body from the inbox clipper or WebFetch result.
Do not add line breaks to a verbatim body just to satisfy the line count.
EOF
  exit 2
fi

# Success
exit 0
