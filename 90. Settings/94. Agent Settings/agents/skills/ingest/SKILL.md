---
name: "ingest"
description: "Ingest a URL, file, raw text, or Inbox item into the LLM Wiki with the purpose gate, mothership link search, raw-source preservation, Wiki compilation, index/log update, and review; also responds to /ingest and 인제스트."
---

# ingest

Use this skill when the user asks to run `/ingest` or to ingest a URL, file, raw text, or Inbox item into the LLM Wiki.

## Command Template

Read `.codex/commands/ingest.md` and follow it as the runtime entrypoint. Always read [[Core Context]] first.

Other harnesses that discover this skill (Antigravity, Gemini CLI, Cursor, and others) follow the same adapter and translate its tool names with the Runtime Tool Compatibility Rules in `AGENTS.md`.

## Non-Negotiables

- Ask the collection-purpose question unless the user explicitly asked you to infer it.
- Search the mothership vault for 2-5 `mainVaultRelated` candidates.
- Preserve raw source body verbatim under `## Original Content`.
- Move Inbox files only after preservation checks pass.
- Academic papers (DOI/arXiv/Abstract+References) trigger Paper Ingest Mode — read `90. Settings/Skills/paper-ingest.md` for the 12-step atomization pipeline and the `p7_verify.py` gate.
- New Wiki pages get `explored: false`.
- If the source's author/primary speaker has a persona card in `20. Wiki/26. Personas/`, accumulate verbatim quotes + timeline + log per Step 3.5; never create a new persona during ingest.
- High-confidence or synthesis-heavy pages get a `> [!note] Bias Check` callout.
- Update `index.md` and `log.md`.

## Related

- Codex command: `.codex/commands/ingest.md`
- Claude mirror: `.claude/commands/ingest.md`
- Hook: `.codex/hooks/post-write.sh` (coordinator: runs `validate-raw-source.sh` on each touched Raw Source, then queues `qmd-reindex.sh` once). Without hooks, check `## Original Content` by hand and run `qmd update` after writing.
