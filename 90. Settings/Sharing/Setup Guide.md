# cmds-llm-wiki 셋업 가이드

| 항목 | 내용 |
|------|------|
| 대상 | `cmds-llm-wiki` v1.14.0 |
| 작성 | 2026-06-27 · 갱신 2026-12-05 |
| 전제 | macOS (Linux·Windows 는 본문의 주석 참고) · Obsidian 1.5+ · Claude Code 또는 Codex 등 에이전트 하네스 · Git (선택) |

---

## 1. 이 키트는 무엇인가

Karpathy LLM Wiki 패턴을 그대로 실행 가능한 형태로 옮긴 **Obsidian 볼트 + Claude Code 프로젝트**. 외부 자료 (기사·논문·전사) 를 LLM 이 한 번 컴파일하여 복리로 자라는 persistent wiki 로 축적하는 시스템.

세 가지가 한 폴더에 들어있다.

**1. Obsidian 볼트 골격** — `00. Inbox`, `10. Raw Sources`, `20. Wiki`, `30. Queries`, `40. Paper Analyses`, `80. References`, `90. Settings` 7 폴더 + `index.md` / `log.md`.

**2. 에이전트 harness (작업 11개 × 3표면)** — `.claude/commands/` 의 11 슬래시 명령어 (`/ingest`, `/query`, `/lint`, `/inbox`, `/status`, `/reindex`, `/refresh-context`, `/onboard`, `/capture-tabs`, `/verify`, `/audit`) + `.claude/hooks/` 의 훅 스크립트 3개 (조정자 `post-write.sh` 가 raw source verbatim 검증 `validate-raw-source.sh` 뒤 qmd 재색인 `qmd-reindex.sh` 를 한 번 큐에 넣는다) + `.claude/settings.json`. Codex 와 그 밖의 하네스는 `.agents/skills/` (11) + `.codex/commands/` (adapter 11) + `AGENTS.md` 미러를 쓴다. Codex 설정은 `.codex/hooks.json`·`.codex/config.toml`, Gemini CLI 설정은 `.gemini/settings.json`.

**3. 사용자 맥락 템플릿** — `CLAUDE.md` (스키마), `Core Context.md` (사용자 정체성·재활용 축·철학 placeholder 노트), `90. Settings/Templates/` (노트 템플릿 12종 — raw source · wiki page · query result · MOC · AI research capture · research question · synthesis · persona · paper hub · paper analysis note · atomization SPEC · scale page — + 12-Step Analysis Schemes 스킴 문서), `90. Settings/Sharing/clipper-*.json` 18 개 (Obsidian Web Clipper 사이트별 템플릿).

---

## 2. 자기 볼트로 쓸 수 있는가

**가능. 그게 권장 사용법.**

이 레포 자체가 "fork 해서 본인 볼트로 쓰는" 템플릿이다. 두 가지 운영 모드 중 하나를 선택한다.

### Mode A — Standalone (단독 운영)

별도 PKM 볼트 없이 이 키트 하나만 쓴다. 가장 단순하고 빠른 시작.

- 모든 수집·합성이 이 볼트 안에서 끝남
- `Core Context.md` §5 (Mothership 섹션) 는 비우거나 삭제
- placeholder 중 `{PATH_TO_YOUR_MOTHERSHIP_VAULT}`, `{your-mothership-vault-name}` 무시 가능

### Mode B — Satellite (모선 볼트 연계)

이미 운영 중인 PKM 볼트가 따로 있고, 이 키트를 LLM 전용 satellite 로 둔다. 두 볼트가 cross-reference 로 연결됨.

- `Core Context.md` §5 에 모선 볼트의 시스템 파일 경로 등록
- Raw Source frontmatter 에 `mainVaultRelated`, `mainVaultCmds` 자동 채워짐
- `obsidian://open?vault=...` URL 로 모선 노트 클릭 가능

`Mode A → Mode B` 전환은 언제든 가능 (`Core Context.md` §5 만 채우면 됨).

---

## 3. 셋업 절차

> 💡 **대화형으로 하려면**: Claude Code에서 **`/onboard`** 실행 (트리거: "온보딩해줘", "처음 시작할게"). 아래 Step 1·4·5(위치·placeholder 치환·Core Context)를 필수 질문 인터뷰로 자동 진행한다. 수동으로 하려면 아래 절차를 그대로 따른다.

### Step 1 — 위치 결정 및 이름 변경

`~/Downloads/cmds-llm-wiki/` 는 임시 위치. 영구 위치로 옮기면서 본인 볼트명으로 변경한다.

```bash
mv ~/Downloads/cmds-llm-wiki ~/DEV/my-llm-wiki
cd ~/DEV/my-llm-wiki
```

볼트 이름은 자유. 예: `johndoe-wiki`, `research-vault`, `LLM-Wiki`. **공백 없는 이름 권장** (Claude Code 경로 처리가 더 깔끔).

### Step 2 — Git 원격 분리

원본 템플릿과 본인 볼트의 git 이력을 분리한다. 본인 볼트로 운영할 거라면 fresh 시작이 깔끔.

```bash
rm -rf .git
git init
git add .
git commit -m "init: my llm wiki from cmds-llm-wiki template"
```

업스트림 템플릿 업데이트를 추적하고 싶다면 `git remote add upstream https://github.com/johnfkoo951/cmds-llm-wiki.git` 추가하고 가끔 `git fetch upstream` 으로 변경사항 확인.

ZIP 으로 받았다면 `.git` 폴더가 없으니 `rm -rf .git` 은 건너뛴다. git 은 선택이다. Codex 의 프로젝트 신뢰에도 `git init` 은 필요 없다 (Step 8-1).

### Step 2.5 — 에이전트 설정 링크 만들기 (v1.12.0+)

에이전트 설정의 정본은 `90. Settings/94. Agent Settings/{claude,codex,agents}/` 이고, `.claude/commands` · `.claude/hooks` · `.codex/commands` · `.codex/hooks` · `.agents/skills` 는 그 정본을 가리키는 상대경로 symlink 다. 기기 로컬 파일(`.claude/settings.json`, `.codex/hooks.json`, `.codex/config.toml`, `.gemini/settings.json`)은 점폴더 안의 실제 파일로 두고, 원본은 `90. Settings/94. Agent Settings/local-files/` 에 있다. `.claude/settings.local.json` 은 gitignore 대상인 개인 파일이다.

```bash
cd ~/DEV/my-llm-wiki
bash "90. Settings/Scripts/setup-agent-links.sh"          # 링크가 이미 맞으면 ok 만 출력
bash "90. Settings/Scripts/setup-agent-links.sh" --check  # 바꾸지 않고 보고만, 문제가 있으면 exit 1
```

- ZIP 다운로드·Windows checkout·Obsidian Sync 복사본에서는 링크가 풀려 있을 수 있다. 스크립트가 다시 만들고 훅 실행권한도 켠다.
- 기기 로컬 파일 4개는 없을 때만 `local-files/` 에서 복사한다. 이미 있는 파일은 덮어쓰지 않고, 원본과 다르면 `note` 한 줄만 낸다 (v1.14.0).
- Windows 는 `powershell -ExecutionPolicy Bypass -File "90. Settings\Scripts\setup-agent-links.ps1"` (확인만 하려면 `-Check`). 상대경로 symlink 를 먼저 시도하고 (개발자 모드 또는 관리자 권한 필요) 안 되면 junction 으로 대체한다. junction 은 절대경로를 담으므로 볼트 폴더를 옮기면 다시 실행한다. ZIP 을 풀면 링크가 텍스트 파일이 되므로 Windows 에서는 이 스크립트가 필수다. 훅은 bash (Git Bash 또는 WSL) 가 있어야 돈다.
- 왜 이런 구조인가: Obsidian Sync 는 `.obsidian` 외 점폴더를 동기화하지 않고, 점폴더를 통째로 동기화하면 `.git` 손상·비밀값 유출·머신 전용 훅 경로 실행·symlink 가 실제 폴더로 복제되는 문제가 생긴다. 공유할 설정만 일반 폴더에 두고, 각 기기에서 링크를 한 번 만든다. rsync 류를 쓸 때는 `.git .claude .codex .agents .gemini .smart-env .trash node_modules` 를 제외한다.
- 여러 기기에서 Obsidian Sync 를 쓴다면 Sync 설정의 **"기타 파일 유형(other file types)"** 을 켜야 훅 `.sh` 가 넘어온다.

### Step 3 — Obsidian 볼트로 열기

Obsidian → `Open folder as vault` → `~/DEV/my-llm-wiki/` 선택.

볼트 이름은 Obsidian 사이드바 상단에 폴더명으로 표시됨. 변경하려면 폴더 자체를 rename.

### Step 3-1 — 읽기 화면과 플러그인 (선택, v1.15.0+)

킷은 커뮤니티 플러그인을 싣지 않고 화면 설정도 바꾸지 않는다 (`.obsidian/` 에는 `hotkeys.json` 과 꺼진 스니펫 하나뿐).

- **읽기 화면 스니펫** `artifact-reading`: Settings → Appearance → CSS snippets 에서 켠다. 문서형 타이포그래피(42em 폭, 행간 1.75), 콜아웃·표 카드, 표 안 한국어 어절 단위 줄바꿈, H1 바로 아래의 접힌 `[!summary]- 요약 읽기` 콜아웃을 버튼 모양으로 그린다. 테마 색·글꼴·글자 크기가 바뀌므로 원래 테마를 쓰려면 끈다. 글꼴은 기기에 설치된 IBM Plex Sans KR / Plex Mono 를 쓰고, 없으면 시스템 글꼴로 대체한다 (인터넷에서 받아 오지 않는다). 프론트매터에 `cssclasses: compact-source` 를 넣은 노트는 단락 간격을 좁혀 보여 준다.
- **추천 플러그인** (Settings → Community plugins → Browse):
	- `Fold Properties By Default` — 노트를 열 때마다 속성이 접힌 상태로 시작
	- `Better Mermaid` — Mermaid 도식 클릭 → 확대·이동 창, PNG 저장 (1.0.8 은 Obsidian 1.13 이상). 스니펫을 켜 두면 이 창의 오른쪽 아래 모서리를 끌어 크기를 바꿀 수 있다.
- 두 플러그인을 킷에 넣지 않은 이유: 커뮤니티 스토어에서 받아야 상류의 버그·보안 수정이 계속 들어온다.

### Step 4 — Placeholder 일괄 치환

다음 placeholder 가 여러 파일에 흩어져 있다 (v1.14.0 기준 27 개 파일, placeholder 이름을 설명하는 문서 포함). 아래 sed glob 이 `*.md`/`*.json`/`*.yml`/`*.sh` 를 모두 훑으므로 정확한 파일 수는 신경 쓸 필요 없다. 한 번에 치환한다.

| Placeholder | 치환할 값 (예) | 비고 |
|---|---|---|
| `{your-name}` | `홍길동` | wikilink 친화 (한국어·핸들·실명 모두 가능). YAML 안에서 `"[[홍길동]]"` 형태로 들어감 |
| `{Your Name}` | `Jane Doe` 또는 `홍길동` | 표시용 이름 (Core Context §1) |
| `{PATH_TO_YOUR_LLM_WIKI}` | `$HOME/DEV/my-llm-wiki` 의 실제 값 | 절대경로. `pwd` 결과 그대로 |
| `{your-llm-wiki}` | `my-llm-wiki` | 이 볼트의 폴더명 (= Obsidian 볼트 이름). 스키마의 볼트 표와 예시 wiki 페이지에 쓰인다 |
| `{YYYY-MM-DD}` | `2026-12-04` | 오늘 날짜. `index.md`, `log.md`, `Core Context.md` 세 파일에서만 치환한다. 커맨드·템플릿·스키마에 있는 같은 토큰은 형식 표기라 그대로 둔다 |
| `{PATH_TO_YOUR_MOTHERSHIP_VAULT}` | `$HOME/Vaults/Main-PKM` 의 실제 값 | Mode B 전용. Mode A 면 무시 |
| `{PATH_TO_YOUR_MOTHERSHIP}` | (위와 동일) | 일부 파일에서 다른 키 이름 사용 |
| `{your-mothership-vault-name}` | `Main-PKM` | Mode B. 모선 폴더명만 (경로 X). `obsidian://open?vault=` URL 에 들어감 |
| `{PATH_TO_YOUR_ESSAYS}` | 본인 에세이 폴더 경로 | 선택. `/refresh-context` 만 쓴다. 안 쓰면 그대로 둔다 |

> 아래 명령은 macOS 용이다 (`sed -i ''`). Linux 에서는 `sed -i ''` 를 `sed -i` 로 바꾼다. `find … -exec … {} +` 형태라 `90. Settings/` 처럼 공백이 든 경로에서도 안전하다.

#### 일괄 치환 명령어 (Mode A — 단독 운영)

```bash
cd ~/DEV/my-llm-wiki

LC_ALL=C find . -type f \( -name "*.md" -o -name "*.yml" -o -name "*.json" -o -name "*.sh" \) \
  -not -path "./.git/*" -not -name "README*.md" -not -name "CHANGELOG.md" -not -name "Setup Guide.md" -not -name "onboard.md" \
  -exec sed -i '' \
  -e 's|{your-name}|홍길동|g' \
  -e 's|{Your Name}|홍길동|g' \
  -e "s|{PATH_TO_YOUR_LLM_WIKI}|$PWD|g" \
  -e "s|{your-llm-wiki}|$(basename "$PWD")|g" \
  {} +

# 날짜는 세 파일에서만 바꾼다
LC_ALL=C sed -i '' -e "s|{YYYY-MM-DD}|$(date +%Y-%m-%d)|g" index.md log.md "Core Context.md"
```

`log.md` 의 날짜를 꼭 함께 바꾼다. `## [{YYYY-MM-DD}] create | …` 제목이 남아 있으면 `recent-log.py` (`/status` 가 쓴다) 가 log 를 malformed 로 보고한다.

#### 일괄 치환 명령어 (Mode B — 모선 연계)

위에 더해서 모선 경로·이름도 함께 치환.

```bash
LC_ALL=C find . -type f \( -name "*.md" -o -name "*.yml" -o -name "*.json" -o -name "*.sh" \) \
  -not -path "./.git/*" -not -name "README*.md" -not -name "CHANGELOG.md" -not -name "Setup Guide.md" -not -name "onboard.md" \
  -exec sed -i '' \
  -e "s|{PATH_TO_YOUR_MOTHERSHIP_VAULT}|$HOME/Vaults/Main-PKM|g" \
  -e "s|{PATH_TO_YOUR_MOTHERSHIP}|$HOME/Vaults/Main-PKM|g" \
  -e 's|{your-mothership-vault-name}|Main-PKM|g' \
  {} +
```

#### 치환 검증

치환 후 남은 placeholder 가 있는지 확인.

```bash
grep -rn "{your-name}\|{Your Name}\|{PATH_TO\|{your-mothership\|{your-llm-wiki}" \
  --include="*.md" --include="*.json" --include="*.yml" --include="*.sh" \
  -l | grep -v ".git"

grep -n "{YYYY-MM-DD}" index.md log.md "Core Context.md"
```

두 번째 출력은 비어 있어야 한다. 첫 번째 출력에는 placeholder 이름을 설명하는 문서만 남는다: `README.md`, `README.ko.md`, `CHANGELOG.md`, 이 가이드, `onboard.md`, 그리고 `{PATH_TO_YOUR_ESSAYS}` 를 쓰는 `refresh-context` 문서 2개. 그 밖의 파일이 나오면 치환 누락이다. Mode A 라면 `{PATH_TO_YOUR_MOTHERSHIP*}` `{your-mothership-vault-name}` 이 든 파일도 남지만 무해하다 (해당 섹션을 안 쓰므로). `{PATH_TO_YOUR_ESSAYS}` 는 `/refresh-context` 를 쓰기 전까지 남아 있어도 된다.

### Step 5 — Core Context 채우기

`Core Context.md` 를 열어 본인 맥락으로 채운다. 이 노트는 LLM 이 모든 ingest / query / lint **전에** 먼저 읽는 사용자 맥락 앵커.

#### 필수 섹션

**§1 정체성** — 이름, 역할, 전문 분야, 주 활동 영역, 그리고 **연속성 선언** (현재 활동이 과거의 어떤 질문에서 출발했는지 1~3 문장).

**§2 재활용 축 5~9 개** — "이 소스가 어디에 쓰일 것인가" 의 축. 7 개 권장. 예: 학술 / 저술 / 강의 / 컨설팅 / 제품 / 에세이 / 커뮤니티. 너무 적으면 모든 수집이 같은 축으로 쏠리고, 너무 많으면 축 자체가 무의미.

#### 옵션 섹션

**§3 개인 프레임워크** — 자체 지식 관리 프레임워크가 있으면 기록.

**§4 철학 3~5 개** — LLM 이 ingest 시 "내 철학과 정렬되는가" 판단할 원칙.

**§5 모선 볼트** — Mode B 일 때만 채움. Mode A 면 섹션 통째로 삭제 권장.

#### 채우는 3 가지 방식

방식 1. **직접 작성** — 섹션별로 직접 입력.

방식 2. **기존 기록에서 추출** — 블로그·노트·에세이가 있으면 LLM 에게 "이 글들을 읽고 Core Context 를 채워줘" 라고 요청.

방식 3. **STT 인터뷰** — 마이크로 자기소개·목적·철학 녹음 → LLM 에게 정리 요청.

#### 마무리

- frontmatter `status: template` → `status: active` 로 변경
- frontmatter `snapshot_date` 오늘 날짜
- `version: "1.0"` 유지

### Step 6 — qmd 설치 (선택, 권장)

로컬 검색 엔진. BM25 + 의미 검색 + HyDE 모두 지원. Claude Code 의 MCP 도구로 wiki 검색 가능.

```bash
npm install -g @tobilu/qmd   # Node.js 의 npm 필요 — https://github.com/tobi/qmd

mkdir -p ~/.config/qmd
cp "90. Settings/qmd-config-template.yml" ~/.config/qmd/index.yml

# index.yml 안의 {PATH_TO_YOUR_LLM_WIKI} 가 Step 4 에서 이미 치환됐는지 확인
grep "{PATH_TO" ~/.config/qmd/index.yml  # 출력 없어야 정상

# (선택) 임베딩 모델 (한국어 지원)
echo 'export QMD_EMBED_MODEL="hf:Qwen/Qwen3-Embedding-0.6B-GGUF/Qwen3-Embedding-0.6B-Q8_0.gguf"' >> ~/.zshrc
source ~/.zshrc

qmd update && qmd embed
```

설치 후 Claude Code 안에서 `mcp__qmd__query` 도구로 검색 가능. PostToolUse 훅의 조정자 (`post-write.sh`) 가 wiki 편집 뒤 `qmd-reindex.sh` 를 불러 인덱스 갱신을 한 번 큐에 넣는다. 훅은 임베딩 모델을 강제하지 않고 환경에 있는 `QMD_EMBED_MODEL` 을 그대로 따른다. qmd 가 없으면 재색인 단계만 조용히 건너뛴다.

### Step 7 — Obsidian Web Clipper (선택)

`90. Settings/Sharing/clipper-*.json` 의 18 개 사이트별 템플릿 (Article / YouTube / Substack / X / arXiv / Hacker News / Stibee 등) 을 Obsidian Web Clipper 에서 import.

브라우저에서 Web Clipper 확장 설치 → Settings → Templates → Import → JSON 파일 선택.

자료를 클리핑하면 `00. Inbox/` 의 적절한 서브폴더로 자동 저장. 이후 `/inbox` 또는 `/ingest` 로 처리.

### Step 8 — Claude Code 첫 실행

```bash
cd ~/DEV/my-llm-wiki
claude
```

#### 첫 명령어 추천 순서

```text
/status
```

볼트 상태 점검. 카운트, Core Context snapshot 나이, inbox 백로그 표시.

```text
/ingest <URL>
```

관심 기사·논문 하나로 첫 ingest. **목적 질문이 뜨면 §2 재활용 축 중 하나 골라서 답변** — 이게 "미래의 나에게 보내는 편지" 의 핵심. Raw Source + 10~15 wiki 페이지가 생성됨.

```text
/query <질문>
```

방금 쌓은 wiki 로 첫 질의.

```text
/lint
```

건강도 체크 — orphan, broken link, contradiction, stale 페이지 점검.

### Step 8-1 — Codex 첫 실행

Codex 는 `CLAUDE.md` 대신 `AGENTS.md` 를, 슬래시 커맨드 대신 `.agents/skills/` 의 스킬 11개를 읽는다 (Codex CLI 0.172 에서 확인). 자세한 안내는 볼트의 `.codex/README.md`.

```bash
cd ~/DEV/my-llm-wiki
codex
```

1. **프로젝트 신뢰** — 대화형 Codex 는 폴더를 처음 열 때 신뢰 여부를 묻는다. 비대화형은 `codex exec --trust` 를 한 번 실행하면 저장된다. `.git` 이 없는 ZIP 폴더도 신뢰가 저장되므로 `git init` 은 필요 없다.
2. **왜 신뢰가 필요한가** — `AGENTS.md` 는 Codex 기본 한도 32 KiB 보다 길다. `.codex/config.toml` (`project_doc_max_bytes = 131072`) 과 `.codex/hooks.json` 은 신뢰한 뒤에만 적용된다. 신뢰 전에는 `AGENTS.md` 의 앞 32 KiB 만 읽힌다. `AGENTS.md` 맨 위의 자가 점검이 이 경우를 다룬다 (마지막 절이 안 보이면 파일을 디스크에서 끝까지 읽는다).
3. **훅 신뢰** — Codex 안에서 `/hooks` 를 열어 PostToolUse 훅을 검토하고 신뢰한다. `.codex/hooks.json` 이 바뀌면 다시 한다.
4. **작업 부르기** — `$status`, `$ingest <URL>`, `$query <질문>`, `$lint` 처럼 `$이름` 으로 부르거나 자연어로 말한다. Codex 에는 사용자 정의 `/이름` 커맨드가 없고, `/status` 는 Codex 내장 세션 상태다. 처음이라면 `$onboard` 부터.

### Step 8-2 — 다른 하네스

Antigravity, Gemini CLI, Cursor, Windsurf, OpenCode, GitHub Copilot 은 루트 `AGENTS.md` 와 `.agents/skills/` 를 읽는다 (Gemini CLI 는 `.gemini/settings.json` 이 `AGENTS.md` 를 읽게 한다). 하네스별 표는 `README.ko.md` 의 "에이전트와 함께 쓰기" 절에 있다. 이 하네스들에는 훅이 배선돼 있지 않으니 쓰기 뒤에 `qmd update` 를 손으로 돌리거나 `reindex` 작업을 부른다.

---

## 4. 개인화 체크리스트

### 필수 항목

- [ ] 폴더 이름 본인 볼트명으로 변경 (`my-llm-wiki` 등)
- [ ] (git 을 쓴다면) `git init` 으로 git 이력 fresh start
- [ ] Placeholder 치환 (`{your-name}`, `{Your Name}`, `{PATH_TO_YOUR_LLM_WIKI}`, `{your-llm-wiki}` 4 종 + 세 파일의 `{YYYY-MM-DD}` + Mode B 면 모선 3 종)
- [ ] `grep -rn "{your-name}\|{PATH_TO" ...` 로 치환 누락 검증
- [ ] `Core Context.md` §1 정체성 작성
- [ ] `Core Context.md` §2 재활용 축 5~9 개 정의
- [ ] `Core Context.md` frontmatter `status: active` + `snapshot_date` 오늘 날짜
- [ ] `index.md` 의 카운트 (현재 예시 wiki 약 16 개) 가 본인 볼트 실제 카운트로 업데이트되도록 첫 `/lint` 실행
- [ ] 에이전트 설정 링크와 기기 로컬 파일 확인 (`bash "90. Settings/Scripts/setup-agent-links.sh" --check` — 실행권한까지 확인)
- [ ] (Codex 를 쓴다면) 프로젝트 신뢰 + `/hooks` 에서 훅 신뢰

### 권장 항목

- [ ] qmd 설치 + 첫 인덱싱
- [ ] Obsidian Web Clipper 템플릿 import (자주 쓰는 사이트만)
- [ ] `Core Context.md` §4 철학 3~5 개 작성
- [ ] `.gitignore` 점검 — 기본값에 `.claude/sessions/`, `.qmd/`, `.obsidian/workspace*` 등 제외 설정됨

### 옵션 항목 (Mode B 만)

- [ ] `Core Context.md` §5 에 모선 볼트 시스템 파일 경로 등록
- [ ] `CLAUDE.md` 의 "메인 볼트 연결" 표 채우기
- [ ] 모선 볼트의 진입점 노트 만들기 (모선 → 위성 wikilink)

### 정리 항목

- [ ] 예시 콘텐츠 처리 결정 — Karpathy 예시 raw source 2 개 + wiki 약 16 개를 (a) 그대로 둘지 (b) 삭제하고 빈 상태로 시작할지. 패턴 학습 목적이면 (a), 처음부터 본인 자료만 원하면 (b).
- [ ] (b) 선택 시: `rm "10. Raw Sources/11. Articles/2026-04-"*.md "20. Wiki"/*/*.md` (21~25 하위 예시 wiki 전체) 삭제 후 `index.md` 재생성 (`/lint`)

---

## 5. 자주 묻는 질문

### Q. 볼트명은 어디서 정의되나

Obsidian 은 **폴더명을 볼트명으로 사용**. 별도 설정 파일 없음. 폴더를 rename 하면 자동 반영.

`obsidian://open?vault=...` URL 의 `vault=` 값은 Obsidian 의 vault ID (= 폴더명). Mode B 의 모선 볼트 참조에서 이 값을 사용.

### Q. 폴더 이름의 숫자 prefix (`10.`, `20.`) 를 바꿔도 되나

가능. 단 `CLAUDE.md` 의 "Folder Structure" 섹션과 `.claude/commands/*.md` 안의 경로 참조도 같이 수정해야 함. 권장하지 않음 (Karpathy / cmds 컨벤션을 깨뜨려서 다른 사람 자료와 호환성 떨어짐).

### Q. Mode A 로 시작했다가 나중에 Mode B 로 전환하려면

`Core Context.md` §5 만 채우면 됨. 기존 raw source 의 frontmatter 에 `mainVaultRelated` 가 비어있는 건 그대로 두거나, `/lint` 실행 시 LLM 에게 "기존 raw source 들의 mainVaultRelated 를 backfill 해달라" 고 요청.

### Q. CLAUDE.md 를 내 입맛대로 수정해도 되나

권장. CLAUDE.md 는 LLM 의 행동 규칙. 본인 워크플로우에 맞게 추가/삭제/수정. 단 다음 4 가지는 유지 권장.

- YAML 2 SPACES / Body TAB 규칙
- Wikilink in YAML quoted (`"[[link]]"`)
- 필수 7 프로퍼티 (`type`, `aliases`, `description`, `author`, `date created`, `date modified`, `tags`)
- 3-Layer 아키텍처 (Raw Sources / Wiki / Schema)

이건 Karpathy 패턴의 골격이라 깨뜨리면 다른 슬래시 명령어들이 망가짐.

### Q. `description` 필드를 한국어로 써도 되나

가능하지만 권장하지 않음. `description` 은 **LLM 에게 주는 hint** 라서 영어가 토큰 효율 + 모델 이해도 모두 나음. 본인이 읽을 설명은 본문에 한국어로 쓰면 됨.

### Q. Research Question / Synthesis 카드는 언제 쓰나

(v1.9.0+) 일반 wiki 페이지가 "알게 된 것" 이라면 두 카드는 "묻고 있는 것 / 주장하는 것" 이다.

- **Research Question** (`20. Wiki/25. Questions/RQ-{slug}.md`, `Template_Research Question`) — 여러 페이지에서 반복 등장하거나 실제 산출물 (논문·책·블로그 시리즈·제품 결정) 로 이어질 질문. `> [!question] Open Question` 콜아웃에서 승격하고 `sourceCallout` 으로 역추적. `status` (open → investigating → answered / parked) 로 질문의 생애를, `feedsInto` 로 어느 산출물로 흘러가는지 추적.
- **Synthesis** (`30. Queries/`, `Template_Synthesis`) — `/query` 가 반응형 답변이라면 synthesis 는 능동 논증: `thesis` 한 문장을 근거와 함께 방어. 반론은 지우지 않고 `counters` + `> [!warning]` 콜아웃으로 보존.
- 둘 다 **필수 아님**. 위키가 축적 단계일 때는 없어도 되고, 산출물 단계로 넘어갈 때 도입하면 된다. 엄밀한 인용이 필요한 산출물 (논문·책) 이 목표면 `CLAUDE.md` 의 "Citation Standard (옵션)" 섹션 (BetterBibTeX citekey + `[@citekey]`) 을 함께 채택.

### Q. 논문 (paper) 은 어떻게 ingest 하나

(v1.10.0+) `/ingest` 에 DOI·arXiv·저널 URL 또는 논문 PDF 를 주면 **Paper Ingest Mode** 가 자동 발동한다 — Standard 의 10~15 위키 페이지 대신, 논문 한 편을 `40. Paper Analyses/{citekey}/` 아래 **12단 분석** (허브 S00 + 지식 원자 30~100+) 으로 해부한다. 집필 시 인용·팩트체크·paraphrase 대조가 목적. 질문은 2개만 (수집 목적/타깃 RQ + 논문 유형). 전체 방법은 **`90. Settings/Sharing/Paper Ingest Guide.md`** (12단계 설명 포함) 참고. 가볍게 수집만 하려면 P-0 질문에서 "단순 수집" 을 고르면 Standard 로 전환된다.

### Q. PostToolUse 훅이 동작 안 한다

```bash
ls -la .claude/              # hooks 가 symlink(l) 로 보여야 함
bash "90. Settings/Scripts/setup-agent-links.sh"   # 링크 복구 + 기기 로컬 파일 복사 + chmod +x
cat .claude/settings.json  # PostToolUse 블록이 post-write.sh 를 가리키는지 확인
```

v1.14.0 부터 훅 배선은 조정자 하나다. `.claude/settings.json` (Claude Code) 과 `.codex/hooks.json` (Codex) 이 `post-write.sh` 를 부르고, 조정자가 ① 건드린 Raw Source 검증 (`validate-raw-source.sh`) ② Inbox 밖의 `.md` 가 바뀌었으면 qmd 재색인 큐 (`qmd-reindex.sh`, 한 번) 순으로 돈다.

- **옛 배선이 남아 있을 때**: v1.13 이하에서 올라온 볼트의 `.claude/settings.json` 은 스크립트가 덮어쓰지 않는다 (`--check` 가 `note … differs` 로 알려 준다). 새 배선으로 바꾸려면 `90. Settings/94. Agent Settings/local-files/claude-settings.json` 을 `.claude/settings.json` 위에 복사한다. `.codex/hooks.json` 도 같다.
- **Codex**: 프로젝트를 신뢰했는지, `/hooks` 에서 훅을 신뢰했는지 확인한다. 둘 중 하나라도 빠지면 훅은 돌지 않는다.
- **조용히 끝나는 경우**: JSON 파서가 하나도 없거나 (`jq` → 실제로 도는 `python3`/`python` → `perl` JSON::PP 순으로 찾는다), 파일 수정이 아닌 payload 이거나, qmd 가 설치돼 있지 않으면 훅은 오류 없이 끝난다.
- **Windows**: 훅은 bash 스크립트라 `PATH` 에 bash (Git Bash 또는 WSL) 가 있어야 한다. Git Bash 에서는 조정자가 `C:\…` 경로를 `cygpath` 로 바꾸고 함께 설치된 `perl` 로 payload 를 읽으므로 `jq` 가 없어도 된다 (Windows 11 의 Claude Code 에서 확인). Codex 의 Windows 네이티브 실행은 확인하지 못했다.

훅이 없어도 ingest 자체는 진행된다. Raw Source 에 `## Original Content` 섹션이 없거나 그 본문이 너무 짧으면 (비어 있지 않은 줄 20줄 미만이면서 2000자 미만. `status: stub` 은 길이 검사만 면제) 조정자가 exit 2 로 막는다. 훅을 못 쓰는 환경에서는 이 섹션을 직접 확인하고 쓰기 뒤에 `qmd update` 를 손으로 돌린다.

---

## 6. 다음 단계

- 첫 `/ingest` 후 wiki 가 어떻게 자라는지 관찰
- 10~20 회 ingest 누적되면 `/query` 의 답변 품질이 눈에 띄게 좋아짐
- 같은 질문이 여러 페이지에서 반복되면 Open Question 콜아웃을 `20. Wiki/25. Questions/` 의 **Research Question 카드**로 승격 — 답이 아니라 질문 자체를 추적 (v1.9.0+, 위 FAQ 참고)
- 하나의 주장을 방어할 단계가 되면 `30. Queries/` 에 **Synthesis 카드** — thesis + 근거 + 반론 + gap (v1.9.0+)
- 논문을 본격적으로 파야 하면 **Paper Ingest Mode** — `/ingest` 에 DOI/arXiv/PDF 를 주면 12단 분석 (허브 + 지식 원자) 으로 해부 (v1.10.0+, `Paper Ingest Guide` 참고)
- 한 달 후 `/refresh-context` 로 Core Context 재스냅샷 (philosophy drift 반영)
- 100+ 페이지 도달하면 qmd 의 의미 검색 (`mcp__qmd__query` vec/hyde) 진가가 드러남

---

## 7. 참고

- 원본 Karpathy LLM Wiki Gist: `https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f`
- 템플릿 레포: `https://github.com/johnfkoo951/cmds-llm-wiki`
- 자매 레포 (모선 패턴): `https://github.com/johnfkoo951/cmds-system-files`
- 라이브 쇼케이스: `https://llm-wiki.cmdspace.work`
