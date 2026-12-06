---
description: Run Codex-compatible health checks for the LLM Wiki, including schema, links, cross-vault fields, Exploration Gate, v5 verification fields, and Core Context freshness.
---

# /lint — Codex LLM Wiki Health Check

Follow [[AGENTS.md]] and read [[Core Context]] first. The local skill `.agents/skills/lint/SKILL.md` is the detailed companion spec; this command is the Codex entrypoint.

## Checks

1. Inventory `10. Raw Sources/**/*.md`, `20. Wiki/**/*.md`, `30. Queries/**/*.md`, `index.md`, and `log.md`.
2. Compare actual counts with `index.md`.
3. Find orphan Wiki pages by collecting inbound `[[wikilinks]]`.
4. Find broken wikilinks.
5. List `> [!warning] Contradiction` callouts.
6. Flag low-confidence pages not updated in 30+ days.
7. Check MOC coverage.
8. Check raw-source `collectionPurpose`, `mainVaultRelated`, and `mainVaultCmds`.
9. Check Wiki-page `mainVaultRelated` and `mainVaultCmds`.
10. Check `explored` coverage and list pages missing the property. Count read backlog over claim-card types only (`wiki-page`, `research-question`, `persona`); report `type: moc` map review on a separate line (the key is optional for MOCs).
11. Check v5 verification coverage: `claimType`, `evidenceScope`, `verificationStatus`, `verifiedAt`, `verifiedBy`, `disputed`.
12. Check bias coverage for high-confidence pages and synthesis-heavy guides.
13. Check cross-vault links: `mainVaultRelated` Obsidian URLs and `mainVaultCmds` format.
14. Check attachment paths against `80. References/Attachments/`.
15. Check `Core Context.md` `snapshot_date` against the current date and, when §5 registers mothership system files, against their `date modified` (skip when no mothership is configured).
16. Check `20. Wiki/26. Personas/` health (v6.3): `personaOf` resolves, `personaMaturity` valid, Simulation Boundary + Accumulation Log present, entity-vs-persona `source` drift (accumulation backlog), and one grep-verified Quote Bank sample per persona.
17. Run `python3 "90. Settings/Scripts/check-wiki-pages.py" .` for page body format (fixed sections and order, footnote pairs). Details: `.agents/skills/lint/SKILL.md` Step 9b.

## Output

Report:

- Stats
- Orphans
- Broken links
- Contradictions
- Stale pages
- Index issues
- v2 field coverage
- Exploration Gate coverage
- v5 verification coverage
- Bias-check coverage
- Cross-vault link integrity
- Core Context freshness
- Page body format (errors and warnings from `check-wiki-pages.py`)
- Recommended fixes, ordered by impact and effort
