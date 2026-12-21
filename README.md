# cmds-llm-wiki

**🇬🇧 English** · [🇰🇷 한국어](./README.ko.md)

> **An LLM Wiki vault template** — the Karpathy LLM Wiki pattern + a "letter to your future self" purpose question + support for several agent harnesses (Claude Code, Codex, Antigravity, Gemini CLI and others).
>
> It is an Obsidian vault and an agent project at the same time. The LLM compiles outside sources (articles, papers, transcripts) into a persistent wiki that grows with every source you add.

**🌐 Live Showcase**: **[llm-wiki.cmdspace.work](https://llm-wiki.cmdspace.work)** — a 10-section page (architecture, 11 commands, the letter to your future self, quick start)

**Author**: Yohan Koo (CMDSPACE) · [cmdspace.work](https://cmdspace.work) · [@YohanKoo](https://x.com/YohanKoo). A template made from the satellite vault that CMDSPACE runs.

**Current version**: v1.15.0 (2026-12-12) · [Changelog](CHANGELOG.md) · [Release ZIP](https://github.com/johnfkoo951/cmds-llm-wiki/releases/latest)

The schema files (`CLAUDE.md`, `AGENTS.md`), the operation documents and the setup guide are written mostly in Korean. Agents follow them as they are.

---

## What it is

- **A runnable starter kit for the Karpathy LLM Wiki pattern**
  - Three layers: Raw Sources (immutable) → Wiki (maintained by the LLM) → Schema (rules)
  - Three core operations: Ingest, Query, Lint
  - Two key files: `index.md` and `log.md`
- **A letter to your future self** — `/ingest` asks "why are you collecting this?" once, so the wiki does not fill up with fragments nobody needs
- **11 operations on 3 surfaces** — the same operation exists under the same name in three places
  - Claude Code: 11 slash commands in `.claude/commands/` (`/ingest`, `/query`, `/lint`, `/inbox`, `/status`, `/reindex`, `/refresh-context`, `/onboard`, `/capture-tabs`, `/verify`, `/audit`)
  - Codex and other harnesses: 11 skills in `.agents/skills/` + 11 adapters in `.codex/commands/` + `AGENTS.md` (a mirror of `CLAUDE.md`)
  - PostToolUse hook: one coordinator, `post-write.sh`, validates a Raw Source verbatim and then queues qmd reindexing once (3 hook scripts, wired for Claude Code and Codex)
  - What each harness reads and how you call an operation: see "Use it with your agent" below
- **Extras**
  - 18 Obsidian Web Clipper JSON templates (Article, YouTube, Substack, X, arXiv, Stibee and more)
  - 67 Obsidian hotkey bindings (`.obsidian/hotkeys.json`) — heading shortcuts, wikilink and callout insertion, sidebar toggles
  - Reading view CSS snippet (`.obsidian/snippets/artifact-reading.css`, v1.15.0, off by default) — document-style typography, callout and table cards, a "요약 읽기" button for a folded `[!summary]-` callout, Korean table cells that wrap by word
- **Explored learning board** (v1.13.0) — `20. Wiki/24. Maps/Explored 학습 보드.base`. It groups read and unread cards by topic area (MOC) and by type using the `explored` property, and a checkbox marks a card as read. Needs Obsidian 1.9+ Bases
- **Optional mothership vault** — if you already keep a separate PKM vault, this kit can run as its satellite

---

## Sources and references

| Source | Link |
|---|---|
| **Andrej Karpathy — LLM Wiki Gist** | https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f |
| **Karpathy X thread** (2026-04-02) | https://x.com/karpathy/status/2039805659525644595 (an example copy is in `10. Raw Sources/11. Articles/`) |
| **kepano (Steph Ango, Obsidian CEO)** — contamination mitigation | The idea of keeping the agent playground apart from the personal vault |
| **cmds-system-files** (sister repo, mothership pattern) | https://github.com/johnfkoo951/cmds-system-files |

## Related repos

- **[cmds-system-files](https://github.com/johnfkoo951/cmds-system-files)** — the CMDS mothership PKM system (100-900 categories + Connect→Merge→Develop→Share). The sister system this repo can link to as an optional mothership.

---

## Quick start

> **Full setup manual**: `90. Settings/Sharing/Setup Guide.md` (Korean) — Mode A/B, the bulk substitution commands, a verification grep, and 8 FAQ entries. Open it when the steps below are not enough.

### 1. Get the kit (clone or ZIP)

```bash
cd ~/DEV
git clone https://github.com/johnfkoo951/cmds-llm-wiki.git my-llm-wiki
cd my-llm-wiki
```

Without git, download the ZIP from [Releases](https://github.com/johnfkoo951/cmds-llm-wiki/releases/latest) and extract it. After a ZIP download, always run the setup script in step 1-1 once (the `.ps1` on Windows).

### 1-1. Check the agent settings links

The canonical agent settings live in `90. Settings/94. Agent Settings/`. Five subfolders of `.claude/`, `.codex/` and `.agents/` are relative symlinks that point at them (v1.12.0+). On macOS and Linux, git clone keeps the symlinks. After a ZIP download or on Windows the links may be flattened, so run the script once.

```bash
bash "90. Settings/Scripts/setup-agent-links.sh"          # repair links + copy machine-local files + make hooks executable
bash "90. Settings/Scripts/setup-agent-links.sh" --check  # change nothing, only report (exit 1 if something is wrong)
```

- **What the script does** (v1.14.0): it checks and repairs the 5 links. Four machine-local files have to exist as real files inside the dotfolders (`.claude/settings.json`, `.codex/hooks.json`, `.codex/config.toml`, `.gemini/settings.json`). When one is missing, the script copies it from `90. Settings/94. Agent Settings/local-files/`. It never overwrites an existing file.
- **Windows**: `powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1"` (add `-Check` to only report). The full procedure is in "Use it with your agent → Windows" below.
- **Several machines + Obsidian Sync**: Sync does not carry dotfolders (except `.obsidian`). Only the canonical folder arrives, so run the script once on each new machine. Hook `.sh` files arrive only when "other file types" is enabled in the Sync settings. The reasons are in `CLAUDE.md` § Agent Settings 정본과 점폴더 링크.
- **Coming from v1.11.x**: the same script moves the real folders inside the dotfolders to the canonical location and creates the links.

### 2. Open it as an Obsidian vault

Obsidian → Open folder as vault → choose `my-llm-wiki/`.

### 2-1. Reading view and plugins (optional)

The kit ships no community plugins and changes no appearance setting. Both items below are opt-in.

- **Reading view snippet**: Settings → Appearance → CSS snippets → turn on `artifact-reading`. It changes the theme colors, the font and the font size; turn it off and everything returns. It uses IBM Plex Sans KR / Plex Mono when they are installed on your machine and falls back to system fonts otherwise. It does not download fonts.
- **Recommended plugins**: install from Settings → Community plugins → Browse.

| Plugin | What it does |
|---|---|
| Fold Properties By Default | Every note opens with its properties folded to one line |
| Better Mermaid | Click a Mermaid diagram to open it in a zoom and pan window, save as PNG (1.0.8 needs Obsidian 1.13+) |

### 3. Fill in the placeholders

These placeholders are spread over several files. Replace them in one pass:

| placeholder | value (example) | who |
|---|---|---|
| `{your-name}` | a wikilink-friendly name such as `Jane Doe` (it goes into YAML as `"[[Jane Doe]]"`) | everyone |
| `{Your Name}` | display name, `Jane Doe` | everyone |
| `{PATH_TO_YOUR_LLM_WIKI}` | absolute path of this vault (the output of `pwd`) | everyone |
| `{your-llm-wiki}` | folder name of this vault (= the Obsidian vault name) | everyone |
| `{YYYY-MM-DD}` | today's date. Replace it only in `index.md`, `log.md` and `Core Context.md` | everyone |
| `{PATH_TO_YOUR_MOTHERSHIP_VAULT}`, `{PATH_TO_YOUR_MOTHERSHIP}` | absolute path of your separate PKM vault (both names take the same value) | Mode B |
| `{your-mothership-vault-name}` | folder name of the mothership vault (not a path) | Mode B |
| `{PATH_TO_YOUR_ESSAYS}` | folder that holds your own essays. Only `/refresh-context` uses it | optional |

Bulk substitution (this form is for macOS. On Linux write `sed -i` instead of `sed -i ''`):
```bash
cd my-llm-wiki
LC_ALL=C find . -type f \( -name "*.md" -o -name "*.yml" -o -name "*.json" -o -name "*.sh" \) \
  -not -path "./.git/*" -not -name "README*.md" -not -name "CHANGELOG.md" -not -name "Setup Guide.md" -not -name "onboard.md" \
  -exec sed -i '' \
  -e 's|{your-name}|Jane Doe|g' \
  -e 's|{Your Name}|Jane Doe|g' \
  -e "s|{PATH_TO_YOUR_LLM_WIKI}|$PWD|g" \
  -e "s|{your-llm-wiki}|$(basename "$PWD")|g" {} +

# (README*.md, CHANGELOG.md, Setup Guide.md and onboard.md describe the placeholder names, so they are left as they are)

# The date is replaced in three files only (the same token in commands, templates and the schema is a format notation)
LC_ALL=C sed -i '' -e "s|{YYYY-MM-DD}|$(date +%Y-%m-%d)|g" index.md log.md "Core Context.md"
```

For Mode B (with a mothership vault), replace `{PATH_TO_YOUR_MOTHERSHIP_VAULT}`, `{PATH_TO_YOUR_MOTHERSHIP}` and `{your-mothership-vault-name}` with the same `find … -exec sed -i '' … {} +` form. The full command is in `Setup Guide.md` Step 4. In Claude Code, `/onboard` runs the same substitution as an interview.

### 4. Fill in Core Context

In `Core Context.md`:
- §1 Identity (name, role, field, a continuity statement)
- §2 Five to nine reuse axes (where will your knowledge be used?)
- §3 to §5 are optional

### 5. qmd (optional, recommended) — local search engine

```bash
# Install (needs npm from Node.js) — https://github.com/tobi/qmd
npm install -g @tobilu/qmd

# Copy the config file (the path is already filled in if you did step 3 first)
mkdir -p ~/.config/qmd
cp "90. Settings/qmd-config-template.yml" ~/.config/qmd/index.yml
grep "{PATH_TO" ~/.config/qmd/index.yml   # no output means it is fine

# (optional) a multilingual embedding model, useful for Korean
export QMD_EMBED_MODEL="hf:Qwen/Qwen3-Embedding-0.6B-GGUF/Qwen3-Embedding-0.6B-Q8_0.gguf"

# Index
qmd update && qmd embed
```

The kit works without qmd. When qmd is not installed, only the reindex step of the hook is skipped, quietly.

### 6. Obsidian Web Clipper (optional)

Pick the site templates you want from the 18 files in `90. Settings/Sharing/clipper-*.json` and import them in Web Clipper Settings → Templates → Import.

### 7. Run your agent

```bash
cd my-llm-wiki
claude        # Claude Code. For Codex run codex; for other harnesses see the next section
```

Suggested first commands (Claude Code form. In Codex call them as `$status`, `$ingest`):
1. `/onboard` — fill the placeholders and Core Context through an interview (skip it if you did steps 3 and 4 by hand)
2. `/status` — check the state of the vault
3. `/ingest <URL>` — ingest one article you care about (answer the purpose question)
4. `/query <question>` — ask the wiki your first question
5. `/lint` — health check

---

## Use it with your agent

The 11 operations (audit, capture-tabs, inbox, ingest, lint, onboard, query, refresh-context, reindex, status, verify) follow the same documents in every harness. What differs per harness is what gets loaded automatically and how you call an operation.

| Harness | Loaded automatically | How to call an operation | Do once |
|---|---|---|---|
| **Claude Code** | `CLAUDE.md` (when it exists, `AGENTS.md` is not read), `.claude/commands/*.md`, the hook in `.claude/settings.json` | Slash commands such as `/ingest`, `/query <question>` | Nothing besides the setup script |
| **Codex** | `AGENTS.md`, `.agents/skills/<name>/SKILL.md`. `.codex/config.toml` and `.codex/hooks.json` apply only after you trust the project | `$ingest`, `$status`, or natural language. There are no user-defined `/name` commands, and `/status` is a Codex built-in | Trust the project (interactive Codex asks when it first opens the folder; non-interactive: `codex exec --trust` once). Then review and trust the hook in `/hooks` |
| **Antigravity** (IDE, agy CLI) | Root `AGENTS.md` (up to 24,000 bytes per file), `.agents/skills` | `/ingest` or natural language | Nothing. See "Long AGENTS.md" below |
| **Gemini CLI** | `AGENTS.md`, through `context.fileName` in `.gemini/settings.json`. `.agents/skills` after you trust the folder | Name the operation in natural language (for example "ingest the inbox") | Trust the folder |
| **Cursor, Windsurf, OpenCode, GitHub Copilot** | Root `AGENTS.md`, `.agents/skills` | Name the operation in natural language. The Cursor editor, Windsurf and Copilot in VS Code also list skills under `/` | Nothing |

- **Long AGENTS.md**: `AGENTS.md` is about 65 KB. Codex reads only the first 32 KiB until the project is trusted and `.codex/config.toml` (`project_doc_max_bytes = 131072`) applies. Antigravity reads up to 24,000 bytes. For that reason `AGENTS.md` starts with a self-check: if its last section is not in context, read the file from disk to the end before creating or editing pages.
- **Codex and ZIP downloads**: trust is saved for a folder without `.git` too (verified with Codex CLI 0.172). `git init` is not needed. The Codex notes are in `.codex/README.md`.
- **Hooks**: hooks are wired only for Claude Code (`.claude/settings.json`) and Codex (`.codex/hooks.json`). In other harnesses, run `qmd update` by hand or call the `reindex` operation after writing, and check the `## Original Content` section of a Raw Source yourself. The operations work without hooks.
- **Skill folder**: Claude Code does not read `.agents/skills`; it uses `.claude/commands`. Both point at the same operations.
- **Symlinked skill folder**: `.agents/skills` is a symlink in this kit. Codex follows it (verified). For Antigravity, Cursor, Windsurf, OpenCode and Copilot this was not verified: if the skills do not show up, name the operation and have the agent read `.codex/commands/<operation>.md`.

### Windows

1. Extracting the ZIP, or cloning with `core.symlinks=false`, turns the 5 folder links in the dotfolders into small text files that hold a path. In that state commands, skills and hooks are not visible.
2. Run the setup script once in PowerShell (verified on Windows PowerShell 5.1; written to run on PowerShell 7 as well).

	```powershell
	powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1"
	powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1" -Check
	```

3. The script first tries a relative symlink (needs Developer Mode or an elevated shell) and falls back to a directory junction. A junction stores an absolute path, so run the script again after you move the vault folder. Claude Code recognizes commands inside a junction folder (verified on Windows 11 with Claude Code 2.1.323).
4. In a git work tree the script sets `git update-index --skip-worktree` on the changed link paths, so git does not report the junctions as deletions.
5. Hooks are bash scripts. They need a bash on `PATH` (Git Bash or WSL). Without bash, work without hooks and reindex by hand.

---

## Structure

```
cmds-llm-wiki/
├── CLAUDE.md                    # Schema (Claude Code) — rules for the LLM
├── AGENTS.md                    # Schema (Codex and other harnesses) — mirror of CLAUDE.md
├── Core Context.md              # Your context (fill it in)
├── index.md                     # Master index
├── log.md                       # Change log (append-only)
├── README.md                    # This file
├── README.ko.md                 # Korean README
├── CHANGELOG.md                 # Template version history
├── LLM-Wiki-Starter-Kit.md      # Short kit note for sharing
├── .claude/
│   ├── commands/  → symlink     # 11 slash commands (canonical: 90. Settings/94. Agent Settings/claude/commands)
│   ├── hooks/     → symlink     # 3 hook scripts (canonical: …/claude/hooks)
│   └── settings.json            # Machine-local real file (PostToolUse hook wiring)
├── .codex/                      # Codex harness
│   ├── commands/  → symlink     # 11 adapters (canonical: …/codex/commands)
│   ├── hooks/     → symlink     # 3 hook scripts (canonical: …/codex/hooks)
│   ├── hooks.json               # Machine-local real file (PostToolUse hook wiring)
│   ├── config.toml              # Machine-local real file (project_doc_max_bytes)
│   └── README.md                # Codex runtime notes
├── .agents/
│   └── skills/    → symlink     # 11 operation skills (canonical: …/agents/skills)
├── .gemini/
│   └── settings.json            # Machine-local real file (lets Gemini CLI read AGENTS.md)
├── .obsidian/
│   ├── hotkeys.json             # 67 Obsidian hotkey bindings (optional — delete it if you do not like them)
│   └── snippets/artifact-reading.css  # Reading view snippet (off by default)
├── 00. Inbox/                   # Web Clipper landing zone (subfolders 01~05)
├── 10. Raw Sources/             # Immutable originals (subfolders 11~16)
│   └── 11. Articles/            # Includes 2 Karpathy examples
├── 20. Wiki/                    # Wiki maintained by the LLM
│   ├── 21. Concepts/            # Examples (LLM Wiki Pattern and more)
│   ├── 22. Entities/            # Examples (Karpathy, Bush, Memex)
│   ├── 23. Guides/              # Example guides
│   ├── 24. Maps/                # Example MOCs
│   ├── 25. Questions/           # Research Question cards (empty folder, RQ-{slug}.md)
│   └── 26. Personas/            # Persona cards of real people (empty folder, Persona-{Entity}.md, v6.3)
├── 30. Queries/                 # Synthesized query results + synthesis (empty folder, filled by /query)
├── 40. Paper Analyses/          # 12-step paper analysis — hub S00 + knowledge atoms in a {citekey}/ folder (v1.10.0+)
├── 80. References/Attachments/  # All images in one place
└── 90. Settings/
    ├── Templates/               # Obsidian note templates (12) + 12-Step Analysis Schemes
    ├── Sharing/                 # 18 Web Clipper JSON + Setup Guide + Paper Ingest Guide + CLAUDE-Template
    ├── Skills/                  # paper-ingest.md (Paper Ingest Mode resource)
    ├── 94. Agent Settings/      # Canonical agent settings (claude/ · codex/ · agents/) + local-files/ (4 canonical machine-local files)
    ├── Scripts/                 # setup-agent-links.sh/.ps1 · p7_verify.py · recent-log.py · render-persona.rb · validate-cross-vault-links.rb
    └── qmd-config-template.yml  # Local search engine config
```

---

## Core conventions

- **YAML 2 SPACES / Body TAB** (never mixed)
- **Wikilinks in YAML are quoted**: `"[[link]]"`
- **Mermaid labels in double quotes**: `A["label"]`
- **7 required properties**: `type`, `aliases`, `description` (English, a hint for the LLM), `author`, `date created`, `date modified`, `tags`
- **ISO 8601 dates**: `YYYY-MM-DD`
- **New YAML keys in camelCase**: `collectionPurpose`, `mainVaultRelated`, `mainVaultCmds`, `reusableFor`

Details are in `CLAUDE.md`.

---

## About the example content

`10. Raw Sources/` and `20. Wiki/` hold part of the result of ingesting Karpathy's LLM Wiki text. They are samples that **show how the pattern works**:

- `10. Raw Sources/11. Articles/2026-04-12-Karpathy-LLM-Wiki.md`
- `10. Raw Sources/11. Articles/2026-04-02-Karpathy-LLM-Knowledge-Bases-X-Thread.md`
- `20. Wiki/` — about 16 concept, entity, guide and MOC pages (`/lint` recounts the exact number)

Some example wiki pages contain **orphan wikilinks** (links to pages that do not exist yet). This is intended. It shows how a wiki fills in as you repeat `/ingest`.

To start from an empty vault, delete `10. Raw Sources/11. Articles/*.md` and `20. Wiki/**/*.md`.

---

## License and contributing

- Released under the MIT License. See [LICENSE](LICENSE).
- This repo is a **template**. Fork or copy it freely and use it as your own vault.
- Pull requests with improvements are welcome. Keep the placeholders in template files such as `Core Context.md`, `index.md` and `log.md`.

Author: Yohan Koo (CMDSPACE) · [cmdspace.work](https://cmdspace.work) · [@YohanKoo](https://x.com/YohanKoo)

Built on:
- Karpathy's LLM Wiki pattern
- kepano's contamination mitigation idea
- cmds-system-files (sister repo, mothership pattern)
