---
description: "Codex runtime map for this LLM Wiki vault. Explains which files Codex discovers, how to invoke operations, how the instruction size limit and project trust interact, and how project hooks are trusted."
---

# Codex Runtime Map

Verified with Codex CLI 0.172.

Codex reads this vault through four surfaces:

- `AGENTS.md` — project guidance, loaded once per run.
- `.agents/skills/{operation}/SKILL.md` — operation skills. Codex discovers them automatically, also before the project is trusted.
- `.codex/commands/{operation}.md` — Codex tool-translation adapters. Codex does not read this folder by itself. The skills point at these files.
- `.codex/hooks.json` and `.codex/config.toml` — project hooks and project configuration. Both apply only after you trust the project.

## Instruction Size and Trust

`AGENTS.md` is larger than Codex's default 32 KiB project-instruction limit. `.codex/config.toml` raises `project_doc_max_bytes` to 131072 so the whole schema reaches the model.

That file is applied only in a trusted project. Until you trust the project, Codex reads the first 32 KiB of `AGENTS.md` and the later sections are cut off. Interactive Codex asks whether to trust the folder the first time you open it. For non-interactive runs, `codex exec --trust` saves the trust once. If the last section of `AGENTS.md` is not in context, read the file from disk before creating or editing pages.

Trust is also saved for a folder without `.git`, such as an extracted ZIP download. `git init` is not needed.

## Operation Contract

`.agents/skills/{operation}/SKILL.md` is the discovery router. It sends you to the Codex adapter `.codex/commands/{operation}.md`, which carries the procedure with Codex tool names. `.claude/commands/{operation}.md` is the same operation written for Claude Code. When the two differ in detail, the Claude Code file is the fuller specification.

## Invoking Operations

Operation documents say things like "responds to `/ingest`". That slash form is the Claude Code custom-command surface. Codex CLI has no user-defined slash commands, so `/ingest` is not recognized there.

In Codex CLI, use one of these:

- `$ingest`, `$query {question}`, `$lint` — explicit skill mention.
- Natural language that matches the skill `description`, for example "ingest the files in the inbox".
- `/skills`, then pick the operation from the list.

`/status` in Codex CLI is the built-in session status, not this vault's `status` operation. For the vault operation use `$status`.

## Hooks

`.codex/hooks.json` registers one `PostToolUse` hook with the matcher `apply_patch|Edit|Write`. Its command walks up from the current folder to the vault root (the folder that holds `.obsidian`) and runs `.codex/hooks/post-write.sh`. No absolute path, placeholder, or git repository is needed.

`post-write.sh` accepts both payload shapes:

- Claude Code: `tool_input.file_path`
- Codex: `tool_input.command` holding the `apply_patch` body. Paths come from the `*** Add File:`, `*** Update File:`, `*** Delete File:`, and `*** Move to:` lines.

Order of work:

1. Validate every touched Raw Source (`validate-raw-source.sh`). A Raw Source without a `## Original Content` section, or with an empty body, blocks with exit code 2.
2. Run `90. Settings/Scripts/check-harness-parity.sh` only when that script exists and is executable. This kit does not ship one, so the step is skipped.
3. If at least one Markdown file outside `00. Inbox/` changed, queue qmd reindexing once (`qmd-reindex.sh`), also for a multi-file patch.

The hook exits quietly when the payload is not a file edit, when no JSON parser is available (it tries `jq`, then `python3` or `python`, then `perl` with JSON::PP), or when `qmd` is not installed.

Hooks run only in a trusted project, and each new or changed hook has to be reviewed. Open `/hooks` in Codex and trust the handler before relying on it. Do this again after `.codex/hooks.json` changes.

Hooks are a guardrail, not a complete enforcement boundary. Writes made through other routes (for example a shell command) do not trigger them. The operations still work without hooks: after writing, run `qmd update` by hand or use the `reindex` operation.

## Windows

The hook scripts are bash scripts. On Windows they need a bash on `PATH` (Git Bash or WSL). Under Git Bash the coordinator converts `C:\...` paths with `cygpath` and can parse the payload with the bundled `perl`, so `jq` is not required. This path was verified with Claude Code on Windows 11. The command in `.codex/hooks.json` is POSIX shell syntax and was not tested with a native Windows Codex: if it reports an error there, run Codex from WSL or remove the hook entry and reindex by hand.

The dotfolder links (`.codex/commands`, `.codex/hooks`, `.agents/skills`) become plain text files when a ZIP is extracted or when git checks out with `core.symlinks=false`. Run `90. Settings\Scripts\setup-agent-links.ps1` once to recreate them.

## Machine-Local Files

`.codex/hooks.json` and `.codex/config.toml` live inside a dotfolder, which Obsidian Sync does not carry. Their canonical copies are in `90. Settings/94. Agent Settings/local-files/`. The setup script copies a missing file from there and never overwrites an existing one.
