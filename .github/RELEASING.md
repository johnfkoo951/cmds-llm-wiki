# Releasing cmds-llm-wiki

Maintainer notes. Everything under `.github/` stays out of the release ZIP.

## One source

This repository is the only source of the kit. The release ZIP is `git archive` of the tagged commit, built and tested by CI. There is no second copy to sync.

## Release steps

1. Work on a branch (`release/vX.Y.Z`) and open a pull request. `ci.yml` builds the ZIP, unpacks it and runs `pack-test.sh`.
2. Merge the pull request. `main` accepts changes only through pull requests, for admins too.
3. Tag the merge commit and push the tag:
   ```bash
   git tag -a vX.Y.Z -m "vX.Y.Z" <merge-commit> && git push origin vX.Y.Z
   ```
   `release.yml` checks the tag against every version surface, builds and tests the ZIP again, and creates the GitHub Release from the CHANGELOG section with the ZIP and its SHA-256. Re-running the workflow only replaces the assets.
4. Surfaces outside this repository (showcase site, the maintainer's own vault notes) follow the Release.

Run the same checks locally with `bash .github/scripts/pack-test.sh HEAD`. With the pre-push hook installed, pushing a `v*` tag runs them first, including the private patterns.

## Same-change obligations

| When you change | Also change | Enforced by |
|---|---|---|
| the version | `version:` in `CLAUDE.md` and `AGENTS.md`, the top `## vX.Y.Z — YYYY-MM-DD (title)` in `CHANGELOG.md`, `vX.Y.Z (YYYY-MM-DD)` in `README.md`, `README.ko.md` and `LLM-Wiki-Starter-Kit.md` | `check-release-docs.py` |
| example content in `00`–`80` folders | `contentAllowlist` in `.github/release/public-boundary.json` | `check-public-boundary.py` |
| an operation | all three surfaces: `.claude/commands`, `.codex/commands`, `.agents/skills` | `pack-test.sh` |
| shared schema rules | both `CLAUDE.md` and `AGENTS.md` (runtime-specific notes may differ) | review |

## Holding a release

Decisions that no check can measure go in `openReleaseItems` in `.github/release/public-boundary.json`. While the list is not empty, `release.yml` fails. Empty it when the decision is made.

## Public boundary

`public-boundary.json` is public, so it holds only generic rules: real home paths, local bookmark links, filled `session-link` values, public IP addresses, personal e-mail addresses, and the content allowlist. The author credit `구요한` is allowed.

Names that are private in themselves (the maintainer's vaults, hosts, apps) cannot be listed in a public file. Keep them in `~/.config/cmds-llm-wiki/private-patterns.txt` (one regex per line, never committed). `check-public-boundary.py` loads that file when it exists and reports hits by file, line and rule number only. CI does not have the file, so the local pre-push hook runs the full check before a tag leaves the machine:

```bash
git config core.hooksPath .github/hooks   # once per clone
```
