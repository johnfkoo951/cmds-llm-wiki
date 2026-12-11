#!/usr/bin/env python3
"""Check that every place that states the kit version agrees.

One version, many surfaces. This replaces the hand-run "Release Completeness
Gate" rows that live inside the repository:

  CLAUDE.md frontmatter   version: "X.Y.Z"
  AGENTS.md frontmatter   version: "X.Y.Z"           (must equal CLAUDE.md)
  CHANGELOG.md            first "## vX.Y.Z — YYYY-MM-DD (title)" heading
  README.md, README.ko.md "vX.Y.Z (YYYY-MM-DD)"      (date from CHANGELOG)
  LLM-Wiki-Starter-Kit.md "vX.Y.Z (YYYY-MM-DD)"
  --tag vX.Y.Z            the pushed tag, when given

With --notes-out / --title-out it also writes the CHANGELOG section and the
release title for that version, so the GitHub Release text comes from the
same source as the docs.

Standard library only. Exit 0 = consistent, 1 = mismatch, 2 = usage/read error.
"""

import argparse
import re
import sys
from pathlib import Path

FM_VERSION = re.compile(r'^version:\s*"?([0-9]+\.[0-9]+\.[0-9]+)"?\s*$', re.M)
CHANGELOG_HEAD = re.compile(r"^## v([0-9]+\.[0-9]+\.[0-9]+) — ([0-9]{4}-[0-9]{2}-[0-9]{2})(?: \((.+)\))?\s*$", re.M)


def frontmatter_version(path):
    text = path.read_text(encoding="utf-8")
    if not text.startswith("---\n"):
        return None
    end = text.find("\n---", 4)
    m = FM_VERSION.search(text[4:end])
    return m.group(1) if m else None


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("root", nargs="?", type=Path, default=Path("."))
    ap.add_argument("--tag", help="pushed tag, e.g. v1.14.0")
    ap.add_argument("--notes-out", type=Path, help="write this version's CHANGELOG section here")
    ap.add_argument("--title-out", type=Path, help="write the release title here")
    a = ap.parse_args()
    r = a.root
    try:
        claude = frontmatter_version(r / "CLAUDE.md")
        agents = frontmatter_version(r / "AGENTS.md")
        changelog = (r / "CHANGELOG.md").read_text(encoding="utf-8")
    except OSError as e:
        print(f"cannot read: {e}", file=sys.stderr)
        return 2

    errors = []
    head = CHANGELOG_HEAD.search(changelog)
    if not head:
        print("FAIL CHANGELOG.md: no '## vX.Y.Z — YYYY-MM-DD' heading")
        return 1
    version, date, title = head.group(1), head.group(2), head.group(3) or ""
    stamp = f"v{version} ({date})"
    print(f"CHANGELOG top: v{version} — {date}")

    if claude != version:
        errors.append(f"CLAUDE.md frontmatter version {claude!r} != CHANGELOG v{version}")
    if agents != claude:
        errors.append(f"AGENTS.md frontmatter version {agents!r} != CLAUDE.md {claude!r}")
    for name in ("README.md", "README.ko.md", "LLM-Wiki-Starter-Kit.md"):
        p = r / name
        if not p.exists():
            errors.append(f"{name}: missing")
        elif stamp not in p.read_text(encoding="utf-8"):
            errors.append(f"{name}: does not state {stamp!r}")
    if a.tag and a.tag != f"v{version}":
        errors.append(f"tag {a.tag} != CHANGELOG v{version}")

    if a.notes_out or a.title_out:
        start = head.end()
        nxt = CHANGELOG_HEAD.search(changelog, start)
        section = changelog[start: nxt.start() if nxt else len(changelog)].strip()
        section = re.sub(r"\n-{3,}\s*$", "", section).strip()
        if a.notes_out:
            a.notes_out.write_text(section + "\n", encoding="utf-8")
        if a.title_out:
            a.title_out.write_text(f"v{version} — {title}".rstrip(" —") + "\n", encoding="utf-8")

    for e in errors:
        print(f"FAIL {e}")
    if not errors:
        print(f"PASS version surfaces agree on {stamp}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
