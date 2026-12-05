---
description: "Show the current state of the Wiki: counts, recent activity, backlog, Core Context freshness, and major coverage signals."
---

# /status — Codex LLM Wiki Status

This is the Codex mirror of `.claude/commands/status.md`. The operation is read-only: it does not edit files, reindex, or clear Inbox. In Codex CLI call it as `$status`; `/status` there is the built-in session status.

## Process

1. Read `index.md` stats.
2. Run `python3 "90. Settings/Scripts/recent-log.py" --limit 5 --format markdown` from the vault root instead of reading all of `log.md`. Dates sort descending and every entry on the cutoff date is included, so more than 5 may come back. Report the requested and returned counts and the boundary date. If a same-day entry lacks `recordedAt`, report within-day order as unknown. Exit 1 (entries to fix in `log.md`) or exit 2 (read or argument failure) means recent activity is incomplete; say so. If `python3` or the script is missing, fall back to `grep -n '^## \[' log.md | tail -5` and say the list is in file order.
3. Count actual files in Raw Sources, Wiki subfolders, Maps, Queries, Paper Analyses (citekey folders), and Inbox.
4. Check `collectionPurpose` coverage in Raw Sources.
5. Check `mainVaultRelated` coverage in Wiki pages.
6. Check `explored` coverage in Wiki pages; read progress counts claim-card types only, and `type: moc` is reported separately as MOC map review.
7. Check `verificationStatus` coverage in Wiki pages.
8. Read `Core Context.md` `snapshot_date`.
9. Report index drift if actual counts differ from `index.md`.

## Output

```text
LLM Wiki Status
Raw Sources: {n}
Wiki Pages: {n}
Queries: {n}
Inbox: {n}
collectionPurpose: {n}/{N}
mainVaultRelated: {n}/{N}
explored: {n}/{N} (read {r}/{C} claim cards · MOC map review {m}/{M})
verificationStatus: {n}/{N}
Core Context: snapshot {date} ({days} days ago)
Recent Activity: target 5, all boundary-date entries included
Requested: {n}; returned: {n}; boundary date: {date | none}
Within-day order: {by recordedAt | unknown}
- {date} [{operation}] {description}
Issues: ...
```
