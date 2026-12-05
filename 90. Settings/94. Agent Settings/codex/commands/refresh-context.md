---
description: "Refresh Core Context.md from the mothership files registered in §5 (optional) and key essays when snapshot drift is detected."
---

# /refresh-context — Codex Core Context Refresh

Use when `/lint` or `/status` flags Core Context age or mothership drift.

## Process

1. Read current [[Core Context]] frontmatter and sections for identity, reuse axes, system files, and philosophy.
2. (Optional) Re-read the mothership files registered in [[Core Context]] §5. Skip when no mothership is configured.
3. Re-read the key essays listed in [[Core Context]] `source`.
4. Scan recent Permanent Notes for major philosophy drift.
5. Propose a concise diff before applying major semantic changes.
6. If approved or explicitly requested, update [[Core Context]], bump `snapshot_date`, update `date modified`, and append `log.md`.

## Output

Report snapshot age, drift sources, sections changed, essays added, and version bump.
