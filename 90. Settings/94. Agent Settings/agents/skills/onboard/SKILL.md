---
name: "onboard"
description: "Run the first-run setup interview for this LLM Wiki kit: detect unfilled placeholders, ask the essential questions (name, Mode A/B, mothership path, Core Context identity and reuse axes), fill the placeholders, and write Core Context; also responds to /onboard, 온보딩, 처음 시작, setup, and getting started."
---

# onboard

Use this skill when the user asks to run `/onboard`, opens a freshly downloaded kit and asks where to start, or asks to set up or fill the wiki.

## Command Template

Read `.codex/commands/onboard.md` and follow it as the runtime entrypoint. It points to `.claude/commands/onboard.md` for the interview questions and the substitution commands; read that file too.

Other harnesses that discover this skill (Antigravity, Gemini CLI, Cursor, and others) follow the same adapter and translate its tool names with the Runtime Tool Compatibility Rules in `AGENTS.md`.

## Non-Negotiables

- Run the pre-flight check first; if onboarding is already done, ask before re-running.
- Ask a few questions per turn and confirm each answer before writing.
- Show the placeholder values and the Core Context draft, and get confirmation before applying them.
- Fill Core Context (§1 identity, §2 reuse axes) before any ingest.
- Do not ingest, reindex, or create Wiki pages during onboarding.
- Report any placeholders left after the fill.

## Related

- Codex command: `.codex/commands/onboard.md`
- Claude mirror: `.claude/commands/onboard.md`
- Manual steps: `90. Settings/Sharing/Setup Guide.md`
