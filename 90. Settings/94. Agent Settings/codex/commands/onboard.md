---
description: "First-run setup interview for this LLM Wiki kit under Codex: detects what is still unfilled, asks the essential questions, fills the placeholders, and writes Core Context."
---

# /onboard — Codex LLM Wiki Setup (Interview)

Follow [[AGENTS.md]]. This is the Codex mirror of `.claude/commands/onboard.md`. Read that file completely: it holds the interview questions, the substitution commands, and the resume logic. This file only maps its steps to Codex tools. The manual equivalent is `90. Settings/Sharing/Setup Guide.md`.

In Codex CLI, start this operation with `$onboard` or by asking to set up the wiki. `/onboard` is the Claude Code form.

## Codex Tool Map

- Read files with shell reads (`sed`, `cat`) and search with `rg`.
- Ask the interview questions as plain text. There is no `AskUserQuestion` tool; offer Mode A / Mode B as a short numbered choice.
- Run the Pre-flight, Step F1, and Step F3 commands in the shell as the shared spec lists them.
- Write `Core Context.md` with `apply_patch`.

## Process

1. **Pre-flight**: run the detection commands from the shared spec in the vault root. If no placeholder is left and `Core Context.md` has `status: active`, tell the user and ask before re-running.
2. **Interview**: ask Q1–Q5 and the two optional questions from the shared spec, a few per turn. Confirm each answer in one or two sentences. Take the vault path from `pwd`.
3. **Step F1 — placeholders**: show the values and get confirmation before running the substitution. The listed commands use `sed -i ''`, the macOS form; on Linux use `sed -i`. The date placeholder is replaced only in `index.md`, `log.md`, and `Core Context.md`.
4. **Step F2 — Core Context**: draft §1 and §2 (plus optional §3 and §4) from the answers, show the draft, and write it after confirmation. Set `status: active` and `snapshot_date`. In Mode A remove the §5 Mothership section.
5. **Step F3 — verify**: run the leftover-placeholder check and report what remains. In Mode A, leftover mothership placeholders are harmless.
6. **Wrap-up**: summarize what was filled and suggest the next steps from the shared spec. In Codex CLI they are called as `$status`, `$ingest <URL>`, and `$query <question>`; `/status` there is the built-in session status.

## Codex Notes

- Onboarding does not need hooks. `.codex/hooks.json` and `.codex/config.toml` apply only after the project is trusted, and the hook runs only after it is reviewed in `/hooks`. See `.codex/README.md`.
- Do not ingest, reindex, or create Wiki pages during onboarding.
- Resume-safe: on a re-run, the Pre-flight result decides the first unfinished step.

## Output

Report the mode (A or B), the placeholder values applied, the Core Context sections written, any placeholders left, and the suggested next step.
