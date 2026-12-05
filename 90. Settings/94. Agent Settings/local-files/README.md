---
description: "Canonical copies of the machine-local harness files (.claude/settings.json, .codex/hooks.json, .codex/config.toml, .gemini/settings.json). Reference when a new machine has no hooks registered or when changing hook wiring."
---

# local-files

Dotfolders are not carried by Obsidian Sync, and a few harness files have to exist as real files inside them. This folder keeps their canonical copies in a normal, synced folder.

| Canonical copy | Installed as | Read by |
| --- | --- | --- |
| `claude-settings.json` | `.claude/settings.json` | Claude Code (PostToolUse hook) |
| `codex-hooks.json` | `.codex/hooks.json` | Codex (PostToolUse hook, after trust) |
| `codex-config.toml` | `.codex/config.toml` | Codex (`project_doc_max_bytes`, after trust) |
| `gemini-settings.json` | `.gemini/settings.json` | Gemini CLI (`context.fileName`) |

## How they are installed

`90. Settings/Scripts/setup-agent-links.sh` (macOS, Linux) and `setup-agent-links.ps1` (Windows) copy a file from here only when the installed file is missing. An existing file is never overwritten, so local changes stay.

`--check` (`-Check` on Windows) reports a missing file as a problem and reports a file that differs from the canonical copy as a note.

## Changing the wiring

Edit the canonical copy here, then copy it over the installed file by hand on each machine (or delete the installed file and run the setup script again). In Codex, open `/hooks` afterwards and trust the changed hook.
