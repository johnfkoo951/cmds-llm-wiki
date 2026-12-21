# cmds-llm-wiki

[🇬🇧 English](./README.md) · **🇰🇷 한국어**

> **LLM Wiki 볼트 템플릿** — Karpathy LLM Wiki pattern + 미래의 나에게 보내는 편지 + 여러 에이전트 harness (Claude Code · Codex · Antigravity · Gemini CLI 등).
>
> Obsidian 볼트이자 에이전트 프로젝트. 외부 소스 (기사·논문·전사) 를 LLM 이 컴파일하여 복리로 성장하는 persistent wiki 로 축적합니다.

**🌐 Live Showcase**: **[llm-wiki.cmdspace.work](https://llm-wiki.cmdspace.work)** — 10 섹션 상세 페이지 (아키텍처 · 11 commands · 미래의 나에게 보내는 편지 · Quick Start)

**제작**: Yohan Koo (CMDSPACE) · [cmdspace.work](https://cmdspace.work) · [@YohanKoo](https://x.com/YohanKoo). CMDSPACE 에서 운영 중인 satellite 볼트를 템플릿화

**현재 버전**: v1.15.0 (2026-12-12) · [변경 이력](CHANGELOG.md) · [Release ZIP](https://github.com/johnfkoo951/cmds-llm-wiki/releases/latest)

---

## 무엇인가

- **Karpathy LLM Wiki pattern** 의 실행 가능한 시작 킷
  - Raw Sources (불변) → Wiki (LLM 관리) → Schema (규칙) 3-layer
  - Ingest · Query · Lint 3 operations
  - `index.md` + `log.md` 두 개 핵심 파일
- **미래의 나에게 보내는 편지** — `/ingest` 시 "왜 수집?" 목적 질문을 강제하여 파편 축적 방지
- **작업 11개 × 3표면** — 같은 작업이 세 곳에 같은 이름으로 있다
  - Claude Code: `.claude/commands/` 의 11 slash commands (`/ingest`, `/query`, `/lint`, `/inbox`, `/status`, `/reindex`, `/refresh-context`, `/onboard`, `/capture-tabs`, `/verify`, `/audit`)
  - Codex 와 그 밖의 하네스: `.agents/skills/` 의 스킬 11개 + `.codex/commands/` 의 adapter 11개 + `AGENTS.md` (`CLAUDE.md` 미러)
  - PostToolUse 훅: 조정자 `post-write.sh` 하나가 Raw Source verbatim 검증 뒤 qmd 재색인을 한 번 큐에 넣는다 (훅 스크립트 3개, Claude Code 와 Codex 에 배선)
  - 하네스별로 무엇이 읽히고 어떻게 부르는지는 아래 "에이전트와 함께 쓰기" 절
- **부속**
  - 18 Obsidian Web Clipper JSON 템플릿 (Article / YouTube / Substack / X / arXiv / Stibee 등)
  - 67개 Obsidian hotkey 바인딩 (`.obsidian/hotkeys.json`) — heading shortcuts, wikilink/callout 삽입, 사이드바 토글 등
  - 읽기 화면 CSS 스니펫 (`.obsidian/snippets/artifact-reading.css`, v1.15.0, 기본 꺼짐) — 문서형 타이포그래피, 콜아웃·표 카드, 접힌 `[!summary]-` 콜아웃을 "요약 읽기" 버튼으로, 표 안 한국어를 어절 단위로 줄바꿈
- **Explored 학습 보드** (v1.13.0) — `20. Wiki/24. Maps/Explored 학습 보드.base`. `explored` 메타데이터로 읽은 카드와 안 읽은 카드를 주제 영역(MOC)·유형별로 모아 보고, 체크박스로 바로 읽음 표시. Obsidian 1.9+ Bases
- **선택적 mothership 볼트 연계** — 별도 PKM 볼트가 있다면 satellite 로 운영 가능

---

## 출처 및 참고

| 원천 | 링크 |
|---|---|
| **Andrej Karpathy — LLM Wiki Gist** | https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f |
| **Karpathy X thread** (2026-04-02) | https://x.com/karpathy/status/2039805659525644595 (본 레포 `10. Raw Sources/11. Articles/` 에 예시 포함) |
| **kepano (Steph Ango, Obsidian CEO)** — contamination mitigation | 에이전트 playground 와 personal vault 분리 개념 |
| **cmds-system-files** (mothership pattern 자매 레포) | https://github.com/johnfkoo951/cmds-system-files |

## 관련 레포

- **[cmds-system-files](https://github.com/johnfkoo951/cmds-system-files)** — CMDS mothership PKM 시스템 (100-900 카테고리 + Connect→Merge→Develop→Share). 본 레포가 optional mothership 으로 연결할 수 있는 자매 시스템.

---

## 빠르게 시작하기

> **깊이있는 셋업 매뉴얼**: `90. Settings/Sharing/Setup Guide.md` — Mode A/B 구분, sed 일괄 치환 명령어, 검증용 grep, FAQ 8개 포함. 아래 단계로 부족하다면 이 문서를 펼쳐놓고 작업.

### 1. 받기 (clone 또는 ZIP)

```bash
cd ~/DEV
git clone https://github.com/johnfkoo951/cmds-llm-wiki.git my-llm-wiki
cd my-llm-wiki
```

git 없이 받으려면 [Releases](https://github.com/johnfkoo951/cmds-llm-wiki/releases/latest) 의 ZIP 을 풀면 된다. ZIP 으로 받았다면 아래 1-1 의 설정 스크립트를 반드시 한 번 실행한다 (Windows 는 `.ps1`).

### 1-1. 에이전트 설정 링크 확인

에이전트 설정의 정본은 `90. Settings/94. Agent Settings/` 이고, `.claude/` · `.codex/` · `.agents/` 의 하위 폴더 5개는 그 정본을 가리키는 상대경로 symlink 다 (v1.12.0+). git clone 은 macOS·Linux 에서 symlink 를 그대로 받는다. ZIP 으로 받았거나 Windows 라면 링크가 풀려 있을 수 있으니 한 번 실행한다.

```bash
bash "90. Settings/Scripts/setup-agent-links.sh"          # 링크 복구 + 기기 로컬 파일 복사 + 훅 실행권한
bash "90. Settings/Scripts/setup-agent-links.sh" --check  # 바꾸지 않고 보고만 (문제가 있으면 exit 1)
```

- **스크립트가 하는 일** (v1.14.0): 링크 5개를 확인·복구하고, 점폴더 안에 실제 파일로 있어야 하는 기기 로컬 파일 4개(`.claude/settings.json`, `.codex/hooks.json`, `.codex/config.toml`, `.gemini/settings.json`)가 없으면 `90. Settings/94. Agent Settings/local-files/` 의 원본에서 복사한다. 이미 있는 파일은 덮어쓰지 않는다.
- **Windows**: `powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1"` (확인만 하려면 끝에 `-Check`). 자세한 절차는 아래 "에이전트와 함께 쓰기 → Windows".
- **여러 기기 + Obsidian Sync**: Sync 는 점폴더(`.obsidian` 제외)를 옮기지 않는다. 정본 폴더만 Sync 로 넘어오므로 새 기기에서 위 스크립트를 한 번 실행한다. 훅 `.sh` 는 Sync 설정의 "기타 파일 유형(other file types)" 을 켜야 넘어온다. 자세한 이유는 `CLAUDE.md` § Agent Settings 정본과 점폴더 링크.
- **v1.11.x 에서 올라왔다면**: 같은 스크립트가 점폴더 안의 실제 폴더를 정본 위치로 옮기고 링크를 만든다.

### 2. Obsidian 볼트로 열기

Obsidian → Open folder as vault → `my-llm-wiki/` 선택.

### 2-1. 읽기 화면과 플러그인 (선택)

킷은 커뮤니티 플러그인을 싣지 않고 화면 설정도 바꾸지 않는다. 아래 두 가지는 원할 때만 켠다.

- **읽기 화면 스니펫**: Settings → Appearance → CSS snippets → `artifact-reading` 켜기. 테마 색·글꼴·글자 크기가 바뀌고, 끄면 모두 원래대로 돌아간다. IBM Plex Sans KR / Plex Mono 가 기기에 설치돼 있으면 쓰고, 없으면 시스템 글꼴로 대체한다. 글꼴을 인터넷에서 받아 오지 않는다.
- **추천 플러그인**: Settings → Community plugins → Browse 에서 설치한다.

| 플러그인 | 하는 일 |
|---|---|
| Fold Properties By Default | 노트를 열 때마다 속성(프론트매터)이 접힌 한 줄로 시작 |
| Better Mermaid | Mermaid 도식을 클릭하면 확대·이동 창이 열리고 PNG 로 저장 (1.0.8 은 Obsidian 1.13 이상) |

### 3. placeholder 채우기

아래 placeholder 가 여러 파일에 흩어져 있습니다. 한 번에 바꾸세요:

| placeholder | 채울 값 (예시) | 대상 |
|---|---|---|
| `{your-name}` | `홍길동` 같은 wikilink 친화 이름 (YAML 에서 `"[[홍길동]]"` 로 들어간다) | 모두 |
| `{Your Name}` | `Jane Doe` 표시용 이름 | 모두 |
| `{PATH_TO_YOUR_LLM_WIKI}` | 이 볼트의 절대경로 (`pwd` 결과) | 모두 |
| `{your-llm-wiki}` | 이 볼트의 폴더 이름 (= Obsidian 볼트 이름) | 모두 |
| `{YYYY-MM-DD}` | 오늘 날짜. `index.md`, `log.md`, `Core Context.md` 세 파일에서만 바꾼다 | 모두 |
| `{PATH_TO_YOUR_MOTHERSHIP_VAULT}`, `{PATH_TO_YOUR_MOTHERSHIP}` | 별도 PKM 볼트의 절대경로 (두 이름이 같은 값을 가리킨다) | Mode B |
| `{your-mothership-vault-name}` | mothership 폴더 이름 (경로 아님) | Mode B |
| `{PATH_TO_YOUR_ESSAYS}` | 본인 에세이 폴더 경로. `/refresh-context` 만 쓴다 | 선택 |

일괄 치환 (macOS 용이다. Linux 는 `sed -i ''` 를 `sed -i` 로 바꾼다):
```bash
cd my-llm-wiki
LC_ALL=C find . -type f \( -name "*.md" -o -name "*.yml" -o -name "*.json" -o -name "*.sh" \) \
  -not -path "./.git/*" -not -name "README*.md" -not -name "CHANGELOG.md" -not -name "Setup Guide.md" -not -name "onboard.md" \
  -exec sed -i '' \
  -e 's|{your-name}|홍길동|g' \
  -e 's|{Your Name}|홍길동|g' \
  -e "s|{PATH_TO_YOUR_LLM_WIKI}|$PWD|g" \
  -e "s|{your-llm-wiki}|$(basename "$PWD")|g" {} +

# (README*.md, CHANGELOG.md, Setup Guide.md, onboard.md 는 placeholder 이름을 설명하는 문서라 그대로 둔다)

# 날짜는 세 파일에서만 바꾼다 (커맨드·템플릿·스키마의 같은 토큰은 형식 표기다)
LC_ALL=C sed -i '' -e "s|{YYYY-MM-DD}|$(date +%Y-%m-%d)|g" index.md log.md "Core Context.md"
```

Mode B (mothership 연계) 라면 같은 `find … -exec sed -i '' … {} +` 형태로 `{PATH_TO_YOUR_MOTHERSHIP_VAULT}`, `{PATH_TO_YOUR_MOTHERSHIP}`, `{your-mothership-vault-name}` 도 바꾼다. 명령 전체는 `Setup Guide.md` Step 4. Claude Code 에서는 `/onboard` 가 같은 치환을 인터뷰로 진행한다.

### 4. Core Context 채우기

`Core Context.md` 에서:
- §1 정체성 (이름·역할·전문 분야·연속성 선언)
- §2 재활용 축 5~9개 (당신의 지식은 어디에 쓰일 것인가)
- §3~§5 는 선택

### 5. qmd (선택, 권장) — 로컬 검색 엔진

```bash
# 설치 (Node.js 의 npm 필요) — https://github.com/tobi/qmd
npm install -g @tobilu/qmd

# 설정 파일 복사 (3단계 치환을 먼저 했다면 경로가 이미 채워져 있다)
mkdir -p ~/.config/qmd
cp "90. Settings/qmd-config-template.yml" ~/.config/qmd/index.yml
grep "{PATH_TO" ~/.config/qmd/index.yml   # 출력이 없어야 정상

# (선택) 한국어 등 다국어용 임베딩 모델
export QMD_EMBED_MODEL="hf:Qwen/Qwen3-Embedding-0.6B-GGUF/Qwen3-Embedding-0.6B-Q8_0.gguf"

# 인덱싱
qmd update && qmd embed
```

qmd 가 없어도 킷은 동작한다. qmd 가 없으면 훅의 재색인 단계만 조용히 건너뛴다.

### 6. Obsidian Web Clipper (선택)

`90. Settings/Sharing/clipper-*.json` 18개 중 원하는 사이트 템플릿을 Web Clipper Settings → Templates → Import 에서 불러오기.

### 7. 에이전트 실행

```bash
cd my-llm-wiki
claude        # Claude Code. Codex 는 codex, 다른 하네스는 아래 절 참고
```

첫 명령어 추천 순서 (Claude Code 기준. Codex 는 `$status`, `$ingest` 처럼 부른다):
1. `/onboard` — placeholder 치환과 Core Context 를 인터뷰로 채우기 (3·4단계를 손으로 했다면 건너뛴다)
2. `/status` — 현재 볼트 상태 확인
3. `/ingest <URL>` — 관심 기사 하나 ingest (목적 질문에 답해보기)
4. `/query <질문>` — 쌓인 wiki 로 첫 질의
5. `/lint` — 건강도 체크

---

## 에이전트와 함께 쓰기

작업 11개(audit, capture-tabs, inbox, ingest, lint, onboard, query, refresh-context, reindex, status, verify)는 어느 하네스에서나 같은 문서를 따른다. 하네스마다 다른 것은 무엇이 자동으로 읽히는지와 작업을 부르는 방법이다.

| 하네스 | 자동으로 읽히는 것 | 작업 부르는 법 | 처음 한 번 할 일 |
|---|---|---|---|
| **Claude Code** | `CLAUDE.md` (이 파일이 있으면 `AGENTS.md` 는 읽지 않는다), `.claude/commands/*.md`, `.claude/settings.json` 의 훅 | `/ingest`, `/query <질문>` 같은 슬래시 커맨드 | 설정 스크립트 외에는 없다 |
| **Codex** | `AGENTS.md`, `.agents/skills/<이름>/SKILL.md`. `.codex/config.toml` 과 `.codex/hooks.json` 은 프로젝트를 신뢰한 뒤에만 적용된다 | `$ingest`, `$status` 또는 자연어. 사용자 정의 `/이름` 커맨드는 없고 `/status` 는 Codex 내장 명령이다 | 프로젝트 신뢰 (대화형 Codex 는 폴더를 처음 열 때 묻는다. 비대화형은 `codex exec --trust` 한 번). 그다음 `/hooks` 에서 훅을 검토하고 신뢰 |
| **Antigravity** (IDE, agy CLI) | 루트 `AGENTS.md` (파일당 24,000바이트까지), `.agents/skills` | `/ingest` 또는 자연어 | 없다. 아래 "긴 AGENTS.md" 참고 |
| **Gemini CLI** | `.gemini/settings.json` 의 `context.fileName` 으로 `AGENTS.md`. 폴더를 신뢰한 뒤 `.agents/skills` | 자연어로 작업 이름을 말한다 (예: "inbox 를 ingest 해줘") | 폴더 신뢰 |
| **Cursor · Windsurf · OpenCode · GitHub Copilot** | 루트 `AGENTS.md`, `.agents/skills` | 자연어로 작업 이름을 말한다. Cursor 에디터·Windsurf·VS Code 의 Copilot 은 스킬을 `/` 목록에도 보여 준다 | 없다 |

- **긴 AGENTS.md**: `AGENTS.md` 는 약 65 KB 다. Codex 는 프로젝트를 신뢰해 `.codex/config.toml` (`project_doc_max_bytes = 131072`) 이 적용되기 전에는 앞 32 KiB 만 읽고, Antigravity 는 24,000바이트까지만 읽는다. 그래서 `AGENTS.md` 맨 위에 자가 점검이 있다: 마지막 절이 컨텍스트에 보이지 않으면 페이지를 만들거나 고치기 전에 파일을 디스크에서 끝까지 읽는다.
- **Codex 와 ZIP**: `.git` 이 없는 폴더도 신뢰가 저장된다 (Codex CLI 0.172 에서 확인). `git init` 은 필요 없다. Codex 쪽 안내는 `.codex/README.md`.
- **훅**: 훅은 Claude Code (`.claude/settings.json`) 와 Codex (`.codex/hooks.json`) 에만 배선돼 있다. 다른 하네스에서는 쓰기 뒤에 `qmd update` 를 손으로 돌리거나 `reindex` 작업을 부르고, Raw Source 의 `## Original Content` 는 직접 확인한다. 훅이 없어도 작업 자체는 성립한다.
- **스킬 폴더**: Claude Code 는 `.agents/skills` 를 읽지 않고 `.claude/commands` 를 쓴다. 두 곳은 같은 작업을 가리킨다.
- **링크로 된 스킬 폴더**: 이 킷의 `.agents/skills` 는 symlink 다. Codex 는 따라간다(확인). Antigravity, Cursor, Windsurf, OpenCode, Copilot 은 확인하지 못했다. 스킬이 보이지 않으면 작업 이름을 말하고 에이전트가 `.codex/commands/<작업>.md` 를 읽게 한다.

### Windows

1. ZIP 을 풀거나 `core.symlinks=false` 로 clone 하면 점폴더의 폴더 링크 5개가 경로를 담은 작은 텍스트 파일이 된다. 이 상태에서는 커맨드·스킬·훅이 보이지 않는다.
2. PowerShell 에서 설정 스크립트를 한 번 실행한다 (Windows PowerShell 5.1 에서 확인. PowerShell 7 에서도 돌도록 작성).

	```powershell
	powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1"
	powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1" -Check
	```

3. 스크립트는 먼저 상대경로 symlink 를 시도하고 (개발자 모드 또는 관리자 권한 필요), 안 되면 디렉터리 junction 으로 연결한다. junction 은 절대경로를 담으므로 볼트 폴더를 옮겼다면 스크립트를 다시 실행한다. Claude Code 는 junction 폴더의 커맨드를 정상 인식한다 (Windows 11, Claude Code 2.1.323 에서 확인).
4. git 작업 트리라면 스크립트가 바뀐 링크 경로에 `git update-index --skip-worktree` 를 걸어, junction 이 git 에 삭제로 잡히지 않게 한다.
5. 훅은 bash 스크립트다. `PATH` 에 bash (Git Bash 또는 WSL) 가 있어야 돌아간다. bash 가 없으면 훅 없이 쓰고 재색인은 손으로 한다.

---

## 구조

```
cmds-llm-wiki/
├── CLAUDE.md                    # Schema (Claude Code) — LLM 행동 규칙
├── AGENTS.md                    # Schema (Codex 와 그 밖의 하네스) — CLAUDE.md 미러
├── Core Context.md              # 사용자 맥락 (채워서 사용)
├── index.md                     # 마스터 인덱스
├── log.md                       # 변경 이력 (append-only)
├── README.md                    # 영어 README
├── README.ko.md                 # 이 파일
├── CHANGELOG.md                 # 템플릿 버전 이력
├── LLM-Wiki-Starter-Kit.md      # 간이 공유용 킷
├── .claude/
│   ├── commands/  → symlink     # 11 slash commands (정본: 90. Settings/94. Agent Settings/claude/commands)
│   ├── hooks/     → symlink     # 훅 스크립트 3개 (정본: …/claude/hooks)
│   └── settings.json            # 기기 로컬 실제 파일 (PostToolUse 훅 배선)
├── .codex/                      # Codex harness
│   ├── commands/  → symlink     # adapter 11개 (정본: …/codex/commands)
│   ├── hooks/     → symlink     # 훅 스크립트 3개 (정본: …/codex/hooks)
│   ├── hooks.json               # 기기 로컬 실제 파일 (PostToolUse 훅 배선)
│   ├── config.toml              # 기기 로컬 실제 파일 (project_doc_max_bytes)
│   └── README.md                # Codex 런타임 안내
├── .agents/
│   └── skills/    → symlink     # 작업 스킬 11개 (정본: …/agents/skills)
├── .gemini/
│   └── settings.json            # 기기 로컬 실제 파일 (Gemini CLI 가 AGENTS.md 를 읽게 한다)
├── .obsidian/
│   ├── hotkeys.json             # 67개 Obsidian hotkey 바인딩 (선택 — 마음에 안 들면 삭제)
│   └── snippets/artifact-reading.css  # 읽기 화면 스니펫 (기본 꺼짐)
├── 00. Inbox/                   # Web Clipper 수신 (01~05 서브폴더)
├── 10. Raw Sources/             # 불변 원본 (11~16 서브폴더)
│   └── 11. Articles/            # Karpathy 예시 2개 포함
├── 20. Wiki/                    # LLM 관리 위키
│   ├── 21. Concepts/            # 예시 (LLM Wiki Pattern 등)
│   ├── 22. Entities/            # 예시 (Karpathy, Bush, Memex)
│   ├── 23. Guides/              # 예시 가이드
│   ├── 24. Maps/                # 예시 MOC
│   ├── 25. Questions/           # Research Question 카드 (빈 폴더, RQ-{slug}.md)
│   └── 26. Personas/            # 실존 인물 페르소나 카드 (빈 폴더, Persona-{Entity}.md, v6.3)
├── 30. Queries/                 # 합성된 질의 결과 + synthesis (빈 폴더, /query 결과로 채워짐)
├── 40. Paper Analyses/          # 논문 12단 분석 — {citekey}/ 폴더에 허브 S00 + 지식 원자 (v1.10.0+)
├── 80. References/Attachments/  # 모든 이미지 일원화
└── 90. Settings/
    ├── Templates/               # Obsidian 노트 템플릿 (12종) + 12-Step Analysis Schemes
    ├── Sharing/                 # 18 Web Clipper JSON + Setup Guide + Paper Ingest Guide + CLAUDE-Template
    ├── Skills/                  # paper-ingest.md (Paper Ingest Mode 리소스)
    ├── 94. Agent Settings/      # 에이전트 설정 정본 (claude/ · codex/ · agents/) + local-files/ (기기 로컬 파일 원본 4개)
    ├── Scripts/                 # setup-agent-links.sh/.ps1 · p7_verify.py · recent-log.py · render-persona.rb · validate-cross-vault-links.rb
    └── qmd-config-template.yml  # 로컬 검색 엔진 설정
```

---

## 핵심 규약

- **YAML 2 SPACES / Body TAB** (혼용 금지)
- **Wikilink in YAML quoted**: `"[[link]]"`
- **Mermaid 라벨 큰따옴표**: `A["label"]`
- **필수 7 프로퍼티**: `type`, `aliases`, `description` (English, LLM hint), `author`, `date created`, `date modified`, `tags`
- **ISO 8601 날짜**: `YYYY-MM-DD`
- **새 YAML 키는 camelCase**: `collectionPurpose`, `mainVaultRelated`, `mainVaultCmds`, `reusableFor`

자세한 내용은 `CLAUDE.md` 참조.

---

## 예시 컨텐츠 안내

`10. Raw Sources/` 와 `20. Wiki/` 에 Karpathy 의 LLM Wiki 원문을 ingest 한 결과 일부가 예시로 들어있습니다. 이는 **패턴이 어떻게 동작하는지 보여주기 위한** 샘플입니다:

- `10. Raw Sources/11. Articles/2026-04-12-Karpathy-LLM-Wiki.md`
- `10. Raw Sources/11. Articles/2026-04-02-Karpathy-LLM-Knowledge-Bases-X-Thread.md`
- `20. Wiki/` — 개념·엔티티·MOC 약 16개 (정확한 수는 `/lint` 가 재집계)

예시 wiki 페이지 일부에는 **orphan wikilinks** (존재하지 않는 페이지로의 링크) 가 포함되어 있습니다. 이는 의도된 것으로, `/ingest` 를 반복하면서 자연스럽게 채워지는 wiki 의 성장 방식을 보여줍니다.

완전히 빈 상태에서 시작하려면 `10. Raw Sources/11. Articles/*.md` 와 `20. Wiki/**/*.md` 를 삭제하세요.

---

## 라이선스 & 기여

- MIT 라이선스로 배포합니다. 전문은 [LICENSE](LICENSE) 참조.
- 본 레포는 **템플릿** 입니다. 자유롭게 fork·복제하여 본인 볼트로 사용하세요.
- 개선 PR 환영. 단 `Core Context.md`, `index.md`, `log.md` 같은 템플릿 파일은 placeholder 유지.

제작: Yohan Koo (CMDSPACE) · [cmdspace.work](https://cmdspace.work) · [@YohanKoo](https://x.com/YohanKoo)

바탕이 된 것:
- Karpathy 의 LLM Wiki pattern
- kepano 의 contamination mitigation 개념
- cmds-system-files (자매 mothership pattern)
