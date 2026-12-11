#!/usr/bin/env bash
# Build the release ZIP from a git ref the way users get it, unpack it in a
# throwaway folder, and test the unpacked kit. The ZIP that passes is the ZIP
# that ships: release.yml uploads the file this script built.
#
# Usage:  bash .github/scripts/pack-test.sh [REF] [--out DIR] [--check-links] [--release]
#   REF            git ref to archive (default HEAD)
#   --out DIR      keep the ZIP and its .sha256 in DIR
#   --check-links  also check that github.com repo links are public (network)
#   --release      also fail while openReleaseItems in the boundary manifest is not empty
#
# Needs: git, python3, ruby, unzip, bash. Exit 0 = all checks passed.
set -uo pipefail

REF=HEAD
OUT=""
LINKS=""
RELEASE=""
while [ $# -gt 0 ]; do
	case "$1" in
		--out) OUT="$2"; shift 2 ;;
		--check-links) LINKS="--check-links"; shift ;;
		--release) RELEASE="--release"; shift ;;
		-*) echo "unknown option $1" >&2; exit 2 ;;
		*) REF="$1"; shift ;;
	esac
done

ROOT="$(git rev-parse --show-toplevel)"
SCRIPTS="$ROOT/.github/scripts"
VERSION="$(git -C "$ROOT" show "$REF:CLAUDE.md" | sed -n 's/^version:[[:space:]]*"\{0,1\}\([0-9.]*\)"\{0,1\}[[:space:]]*$/\1/p' | head -1)"
[ -n "$VERSION" ] || { echo "no version in $REF:CLAUDE.md" >&2; exit 2; }
NAME="cmds-llm-wiki-v$VERSION.zip"

WORK="$(mktemp -d "${TMPDIR:-/tmp}/pack-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
ZIP="$WORK/$NAME"
KIT="$WORK/x/cmds-llm-wiki"

passed=0
failed=0
pass() { passed=$((passed + 1)); echo "PASS $1"; }
fail() { failed=$((failed + 1)); echo "FAIL $1"; }
check() { local label="$1"; shift; if "$@" >"$WORK/out" 2>&1; then pass "$label"; else fail "$label"; sed 's/^/     /' "$WORK/out" | head -40; fi; }

echo "== pack-test $REF -> $NAME"
git -C "$ROOT" archive --format=zip --prefix=cmds-llm-wiki/ -o "$ZIP" "$REF" || { echo "git archive failed" >&2; exit 1; }

# 1. ZIP structure: what Windows and macOS unzip will see.
check "zip: no .github/.git entries, UTF-8 flag on non-ASCII names, 5 symlinks" \
	python3 -I - "$ZIP" <<'PY'
import stat, sys, zipfile
z = zipfile.ZipFile(sys.argv[1])
bad = []
links = set()
for i in z.infolist():
    n = i.filename
    if n.startswith(("cmds-llm-wiki/.github/", "cmds-llm-wiki/.git/")):
        bad.append(f"maintainer-only entry shipped: {n}")
    if not n.isascii() and not i.flag_bits & 0x800:
        bad.append(f"no UTF-8 flag (Windows shows garbled name): {n}")
    if stat.S_ISLNK(i.external_attr >> 16):
        links.add(n)
want = {f"cmds-llm-wiki/{p}" for p in (".claude/commands", ".claude/hooks", ".codex/commands", ".codex/hooks", ".agents/skills")}
if links != want:
    bad.append(f"symlinks {sorted(links)} != {sorted(want)}")
print("\n".join(bad))
sys.exit(1 if bad else 0)
PY

mkdir -p "$WORK/x"
# macOS /usr/bin/unzip cannot write UTF-8 names (Korean file names fail with a
# "write error" prompt); ditto can. Linux unzip handles them.
if command -v ditto >/dev/null 2>&1; then
	ditto -x -k "$ZIP" "$WORK/x" || { echo "ditto failed" >&2; exit 1; }
else
	unzip -q "$ZIP" -d "$WORK/x" </dev/null || { echo "unzip failed" >&2; exit 1; }
fi
check "unzip: every ZIP entry is on disk" \
	python3 -I - "$ZIP" "$WORK/x" <<'PY'
import os, sys, unicodedata, zipfile
names = [i.filename.rstrip("/") for i in zipfile.ZipFile(sys.argv[1]).infolist()]
on_disk = set()
for d, dirs, files in os.walk(sys.argv[2]):
    for n in dirs + files:
        on_disk.add(unicodedata.normalize("NFC", os.path.relpath(os.path.join(d, n), sys.argv[2])))
missing = [n for n in names if unicodedata.normalize("NFC", n) not in on_disk]
print("\n".join(missing))
sys.exit(1 if missing else 0)
PY

# 2. Agent settings links and the setup script's own check.
for l in .claude/commands .claude/hooks .codex/commands .codex/hooks .agents/skills; do
	check "link resolves: $l" test -d "$KIT/$l"
done
check "setup-agent-links.sh --check" bash "$KIT/90. Settings/Scripts/setup-agent-links.sh" --check

# 3. The same operations on all three surfaces.
check "operations: .claude/commands = .codex/commands = .agents/skills" \
	python3 -I - "$KIT" <<'PY'
import sys
from pathlib import Path
k = Path(sys.argv[1])
claude = {p.stem for p in (k / ".claude/commands").glob("*.md")}
codex = {p.stem for p in (k / ".codex/commands").glob("*.md")}
skills = {p.parent.name for p in (k / ".agents/skills").glob("*/SKILL.md")}
print(f"claude {len(claude)} / codex {len(codex)} / skills {len(skills)}")
if not (claude == codex == skills):
    print("only claude:", sorted(claude - codex - skills))
    print("only codex:", sorted(codex - claude))
    print("only skills:", sorted(skills - claude))
    sys.exit(1)
PY

# 4. Every frontmatter parses as YAML (templates hold placeholder tokens and are skipped).
check "frontmatter parses (all .md outside 90. Settings/Templates)" \
	ruby -ryaml -rdate -e '
bad = []
Dir.chdir(ARGV[0]) do
  Dir.glob("**/*.md", File::FNM_DOTMATCH).sort.each do |f|
    next if f.start_with?("90. Settings/Templates/") || File.symlink?(f)
    t = File.read(f, encoding: "UTF-8")
    next unless t.start_with?("---\n")
    fm = t[4..].split(/^---\s*$/, 2).first
    begin
      YAML.safe_load(fm, permitted_classes: [Date, Time])
    rescue => e
      bad << "#{f}: #{e.message.lines.first.strip}"
    end
  end
end
puts bad
exit(bad.empty? ? 0 : 1)' "$KIT"

# 5. Wiki page body format (the kit's own /lint Step 9b checker).
check "check-wiki-pages.py: 0 errors" python3 -I "$KIT/90. Settings/Scripts/check-wiki-pages.py" "$KIT" --quiet

# 6. Hooks really run in a fresh kit: good Raw Sources pass, a bad one is blocked
#    for both the Claude Code payload and the Codex apply_patch payload.
HOOKS="$KIT/.claude/hooks"
for f in "$KIT/10. Raw Sources/"*/*.md; do
	check "raw hook passes example: ${f#$KIT/}" bash "$HOOKS/validate-raw-source.sh" "$f"
done
BAD_REL="10. Raw Sources/11. Articles/zz-pack-test-no-original.md"
printf -- '---\ntype: raw-source\n---\n\nsummary only, no original text\n' > "$KIT/$BAD_REL"
blocked() { # $1 = hook payload; the hook must exit 2
	printf '%s' "$1" | (cd "$KIT" && bash "$HOOKS/post-write.sh"); [ $? -eq 2 ]
}
claude_payload="$(python3 -I -c 'import json,sys; print(json.dumps({"cwd": sys.argv[1], "tool_name": "Write", "tool_input": {"file_path": sys.argv[1] + "/" + sys.argv[2]}}))' "$KIT" "$BAD_REL")"
codex_payload="$(python3 -I -c 'import json,sys; print(json.dumps({"cwd": sys.argv[1], "tool_name": "apply_patch", "tool_input": {"command": "*** Begin Patch\n*** Add File: " + sys.argv[2] + "\n+x\n*** End Patch\n"}}))' "$KIT" "$BAD_REL")"
check "post-write.sh blocks a Raw Source without original text (Claude payload)" blocked "$claude_payload"
check "post-write.sh blocks a Raw Source without original text (Codex apply_patch payload)" blocked "$codex_payload"
rm -f "$KIT/$BAD_REL"

# 7. Public boundary and version surfaces, on exactly what ships.
check "public boundary" python3 -I "$SCRIPTS/check-public-boundary.py" "$KIT" $LINKS $RELEASE
check "release docs agree on one version" python3 -I "$SCRIPTS/check-release-docs.py" "$KIT"

echo "== $passed passed, $failed failed ($NAME)"
if [ "$failed" -eq 0 ] && [ -n "$OUT" ]; then
	mkdir -p "$OUT"
	cp "$ZIP" "$OUT/$NAME"
	(cd "$OUT" && { command -v sha256sum >/dev/null && sha256sum "$NAME" || shasum -a 256 "$NAME"; } > "$NAME.sha256")
	echo "kept $OUT/$NAME"
fi
[ "$failed" -eq 0 ]
