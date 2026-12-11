#!/usr/bin/env python3
"""Check Wiki page body format: fixed sections, their order, and footnotes.

Scope: `type: wiki-page` notes under `20. Wiki/` (MOCs, research questions and
personas have their own templates and are skipped). Read-only; prints one line
per finding and exits 1 when any error is found.

Rules (CLAUDE.md / AGENTS.md, Layer 2):
  error  `## Overview` or `## Related` missing
  error  fixed sections out of order: Overview < Related < Sources < Open Questions
  error  footnote marker `[^key]` with no `[^key]:` definition, or the reverse
  error  footnote definitions outside `## Sources`
  warn   no `> [!tip] Key Insight` callout before `## Overview`
  warn   `## Details` used as the only middle section (name sections for content)
  warn   `## Sources` present but holds no footnote definitions (and no list)

Fenced code blocks and inline code are ignored, so examples in docs do not count.

Usage:
  python3 "90. Settings/Scripts/check-wiki-pages.py" [VAULT] [--path SUBDIR] [--quiet]
"""

import argparse
import re
import sys
from pathlib import Path

FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})")
INLINE_CODE = re.compile(r"`[^`\n]*`")
H2 = re.compile(r"^## +(.+?)\s*$")
DEF = re.compile(r"^\[\^([^\]\s]+)\]:")
MARK = re.compile(r"\[\^([^\]\s]+)\](?!:)")
TYPE = re.compile(r"^type:\s*[\"']?([\w-]+)", re.M)
FIXED = ["Overview", "Related", "Sources", "Open Questions"]


def split_frontmatter(text):
    if text.startswith("---\n"):
        end = text.find("\n---", 4)
        if end != -1:
            return text[4:end], text[end + 4 :]
    return "", text


def body_lines(body):
    """Yield (line_no, line) outside fenced code, with inline code removed."""
    fence = None
    for no, line in enumerate(body.splitlines(), 1):
        m = FENCE.match(line)
        if m:
            tick = m.group(1)[0]
            if fence is None:
                fence = tick
            elif fence == tick:
                fence = None
            continue
        if fence is None:
            yield no, INLINE_CODE.sub("", line)


def check(path):
    errors, warns = [], []
    fm, body = split_frontmatter(path.read_text(encoding="utf-8"))
    m = TYPE.search(fm)
    if not m or m.group(1) != "wiki-page":
        return None

    sections = []  # (name, line_no)
    defs, marks, defs_outside = {}, {}, []
    current = None
    key_insight_before_overview = False
    for no, line in body_lines(body):
        h = H2.match(line)
        if h:
            current = h.group(1)
            sections.append((current, no))
            continue
        if current is None and "[!tip] Key Insight" in line:
            key_insight_before_overview = True
        d = DEF.match(line)
        if d:
            defs.setdefault(d.group(1), no)
            if current != "Sources":
                defs_outside.append(d.group(1))
            line = line[d.end() :]
        for k in MARK.findall(line):
            marks.setdefault(k, no)

    names = [s for s, _ in sections]
    for need in ("Overview", "Related"):
        if need not in names:
            errors.append(f"missing ## {need}")
    pos = [names.index(s) for s in FIXED if s in names]
    if pos != sorted(pos):
        order = " < ".join(s for s in FIXED if s in names)
        errors.append(f"fixed sections out of order (want {order}): {' | '.join(names)}")
    for k in sorted(set(marks) - set(defs)):
        errors.append(f"footnote [^{k}] has no definition (line {marks[k]})")
    for k in sorted(set(defs) - set(marks)):
        errors.append(f"footnote definition [^{k}] is never cited (line {defs[k]})")
    for k in defs_outside:
        errors.append(f"footnote definition [^{k}] is outside ## Sources")
    if not key_insight_before_overview:
        warns.append("no Key Insight callout before ## Overview")
    middle = [s for s in names if s not in FIXED]
    if middle == ["Details"]:
        warns.append("only middle section is ## Details; name sections for their content")
    if "Sources" in names and not defs:
        i = names.index("Sources")
        start = sections[i][1]
        end = sections[i + 1][1] if i + 1 < len(sections) else 10**9
        has_list = any(
            start < no < end and line.lstrip().startswith(("-", "*", "1."))
            and line.strip() not in ("-", "*")
            for no, line in body_lines(body)
        )
        if not has_list:
            warns.append("## Sources is empty; drop it or add footnote definitions")
    return errors, warns


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("vault", nargs="?", default=".")
    ap.add_argument("--path", default="20. Wiki", help="subfolder to scan")
    ap.add_argument("--quiet", action="store_true", help="errors only")
    a = ap.parse_args()
    root = Path(a.vault) / a.path
    if not root.is_dir():
        sys.exit(f"not a folder: {root}")
    pages = n_err = n_warn = 0
    for p in sorted(root.rglob("*.md")):
        r = check(p)
        if r is None:
            continue
        pages += 1
        errors, warns = r
        rel = p.relative_to(a.vault)
        for e in errors:
            print(f"ERROR {rel}: {e}")
        if not a.quiet:
            for w in warns:
                print(f"warn  {rel}: {w}")
        n_err += len(errors)
        n_warn += len(warns)
    print(f"checked {pages} wiki pages: {n_err} errors, {n_warn} warnings")
    sys.exit(1 if n_err else 0)


if __name__ == "__main__":
    main()
