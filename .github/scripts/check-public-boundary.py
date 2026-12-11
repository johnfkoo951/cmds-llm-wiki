#!/usr/bin/env python3
"""Public boundary gate for the cmds-llm-wiki release ZIP.

Run it on the folder that will ship (normally the extracted release ZIP),
not on a working tree, so it sees exactly what users download.

Checks, driven by .github/release/public-boundary.json:
  error  a forbidden pattern (private path, session link, NAS host, e-mail,
         private vault name) appears in any text file
  error  a file under a content folder (00/10/20/30/40/80) is not on the
         content allowlist -- new example content needs a deliberate entry
  warn   an allowlist entry no longer exists
  error  (--check-links) a github.com/<owner>/<repo> link is not publicly
         reachable (a private repo shows as a 404 to readers)
  error  (--release) openReleaseItems is not empty
  error  a maintainer-private pattern matches. Those patterns live in a local
         file that is never committed (the manifest is public, so it can only
         hold generic rules): --private-patterns FILE, else $CMDS_KIT_PRIVATE_PATTERNS,
         else ~/.config/cmds-llm-wiki/private-patterns.txt when it exists.
         One regex per line, '#' starts a comment. Hits print file:line and the
         rule number only, never the matched text, so CI logs cannot leak it.

Read-only, standard library only. Exit 0 = pass, 1 = findings, 2 = usage.

Usage:
  python3 .github/scripts/check-public-boundary.py ROOT [--manifest FILE]
                                                   [--check-links] [--release]
"""

import argparse
import json
import os
import re
import sys
import unicodedata
import urllib.error
import urllib.request
from pathlib import Path

HERE = Path(__file__).resolve().parent
DEFAULT_MANIFEST = HERE.parent / "release" / "public-boundary.json"
DEFAULT_PRIVATE = Path.home() / ".config" / "cmds-llm-wiki" / "private-patterns.txt"
GITHUB_REPO = re.compile(r"https://github\.com/([A-Za-z0-9-]+)/([A-Za-z0-9._-]+?)(?:\.git)?(?=[/\s)\"'`>#]|$)")


def nfc(s):
    return unicodedata.normalize("NFC", s)


def private_rules(arg):
    path = arg or os.environ.get("CMDS_KIT_PRIVATE_PATTERNS") or (DEFAULT_PRIVATE if DEFAULT_PRIVATE.exists() else None)
    if not path:
        return None, []
    lines = Path(path).read_text(encoding="utf-8").splitlines()
    rules = [re.compile(l.strip(), re.M) for l in lines if l.strip() and not l.lstrip().startswith("#")]
    return path, rules


def text_files(root):
    for p in sorted(root.rglob("*")):
        if p.is_symlink() or not p.is_file() or ".git" in p.parts:
            continue
        data = p.read_bytes()
        if b"\0" in data[:8192]:
            continue  # binary
        yield p, data.decode("utf-8", errors="replace")


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("root", type=Path)
    ap.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    ap.add_argument("--check-links", action="store_true")
    ap.add_argument("--release", action="store_true")
    ap.add_argument("--private-patterns", type=Path)
    a = ap.parse_args()
    if not a.root.is_dir():
        print(f"not a folder: {a.root}", file=sys.stderr)
        return 2
    m = json.loads(a.manifest.read_text(encoding="utf-8"))
    rules = [(r["id"], re.compile(r["pattern"], re.M), r["why"]) for r in m["forbidden"]]
    private_path, private = private_rules(a.private_patterns)
    errors, warns = [], []
    repos = set()

    for p, text in text_files(a.root):
        rel = nfc(p.relative_to(a.root).as_posix())
        for rid, rx, why in rules:
            for hit in rx.finditer(text):
                line = text.count("\n", 0, hit.start()) + 1
                errors.append(f"{rel}:{line}: [{rid}] {hit.group(0)!r} — {why}")
        for n, rx in enumerate(private, 1):
            for hit in rx.finditer(text):
                line = text.count("\n", 0, hit.start()) + 1
                errors.append(f"{rel}:{line}: [private-pattern #{n}] matches a maintainer-private pattern")
        repos.update(GITHUB_REPO.findall(text))

    allow = {nfc(x) for x in m["contentAllowlist"]}
    present = set()
    for top in m["contentRoots"]:
        base = a.root / top
        if not base.exists():
            continue
        for p in base.rglob("*"):
            if p.is_file() and p.name != ".gitkeep":
                rel = nfc(p.relative_to(a.root).as_posix())
                present.add(rel)
                if rel not in allow:
                    errors.append(
                        f"{rel}: [content-allowlist] new content file. If it is meant to ship as an "
                        "example, add it to contentAllowlist in .github/release/public-boundary.json"
                    )
    for rel in sorted(allow - present):
        warns.append(f"{rel}: [content-allowlist] listed but not in the release")

    if a.check_links:
        for owner, repo in sorted(repos):
            url = f"https://github.com/{owner}/{repo}"
            req = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "cmds-llm-wiki-ci"})
            try:
                with urllib.request.urlopen(req, timeout=15) as r:
                    status = r.status
            except urllib.error.HTTPError as e:
                status = e.code
            except Exception as e:  # network trouble is not a finding
                warns.append(f"{url}: [link] could not check ({e.__class__.__name__})")
                continue
            if status == 404:
                errors.append(f"{url}: [private-repo-link] readers get 404 (private or missing repo)")
            elif status >= 400:
                warns.append(f"{url}: [link] HTTP {status}")

    if a.release and m.get("openReleaseItems"):
        for item in m["openReleaseItems"]:
            errors.append(f"[open-release-item] {item}")

    for e in errors:
        print(f"FAIL {e}")
    for w in warns:
        print(f"warn {w}")
    print(f"public boundary: {len(errors)} errors, {len(warns)} warnings, "
          f"{len(present)} content files, {len(repos)} github repo links, "
          + (f"{len(private)} private patterns" if private_path else "private patterns not configured"))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
