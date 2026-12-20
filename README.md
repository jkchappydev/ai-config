# ai-config

## 역할

Claude Code와 Codex가 함께 쓰는 개인 AI 지침, 규칙, 스킬, 커맨드를 한 저장소에서 관리한다.
원본은 이 저장소에 두고, `~/.claude`와 `~/.codex`에는 심볼릭 링크만 건다.

| 실제 경로 | 저장소 원본 |
|---|---|
| `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` | `claude/CLAUDE.md` (지침 단일 원본) |
| `~/.claude/rules`, `skills`, `commands` | `claude/rules`, `skills`, `commands` |
| `~/.claude/settings.json` | `claude/settings.json` (기기 전용, git 제외) |

## 사용법

1. 저장소를 클론하고 설치 스크립트를 실행한다. 링크와 플러그인(`plugins.conf`)이 함께 설치된다.
   ```bash
   git clone https://github.com/jkchappydev/ai-config.git ~/ai-config
   cd ~/ai-config && ./install.sh
   ```
2. MCP는 기기마다 한 번 등록한다. 형태는 `claude/mcp.example.json`을 참고한다.
   ```bash
   claude mcp add -s user context7 -- npx -y @upstash/context7-mcp@latest
   claude mcp add -s user playwright -- npx -y @playwright/mcp@latest
   claude mcp add -s user --transport http 21st https://21st.dev/api/mcp --header "x-api-key: <키>"
   ```
3. 지침을 고칠 때는 `claude/CLAUDE.md` 한 곳만 수정한다.
4. 기기 전용 규칙은 `~/.claude/rules/*.local.md`, 서버 접속 정보는 `~/.claude/references/`에 둔다. 둘 다 git에 올리지 않는다.

Windows(Git Bash)에서는 `MSYS=winsymlinks:nativestrict ./install.sh`로 실행한다.

## 규칙

`claude/CLAUDE.md`와 `claude/rules/`의 핵심 내용이다.

1. 응답, 문서, 주석은 한국어로 쓴다. 변수명은 영어 camelCase, 들여쓰기는 2칸이다.
2. 커밋 메시지는 제목 한 줄만 쓰고 공동작성자 표기를 넣지 않는다. 커밋 전 메시지 확인과 미병합 PR 확인을 거친다.
3. 기능 구현은 git worktree에서 진행하고, 애플리케이션 기동과 종료는 사용자가 직접 한다.
4. 기능을 바꾸면 테스트를 함께 작성하고 `./gradlew test`로 검증한다.
5. 작업 맥락은 프로젝트 인수인계 문서(`HANDOFF.md`)에 남긴다. 비밀 정보는 기록하지 않는다.
6. 화면은 장식보다 의미 전달을 우선한다. 새 화면은 `design-taste-frontend`, 기존 화면 다듬기는 `unslop`을 쓴다.
7. 화면 변경은 Playwright로 실제 브라우저에서 확인한 뒤 완료를 보고한다.
8. 설계는 사용자 수백~수천 명 규모를 가정한다. 목록 제한, N+1 회피, 인덱스를 검토한다.
9. UI 문구는 기업용 업무 시스템에 맞는 공식적이고 간결한 문체로 쓴다.
10. Context7은 최신 공식 문서가 실제로 필요한 작업에서만 호출한다.

## 스킬

| 스킬 | 용도 |
|---|---|
| `design-taste-frontend` | 웹 페이지와 화면을 새로 만들 때의 디자인 기준 |
| `unslop` | AI가 만든 티가 나는 기존 화면을 다듬기 |
| `hallmark` | 새 페이지 디자인, 디자인 감사·재설계, URL·스크린샷에서 디자인 추출 |
| `flow-diagram` | 시스템·API 동작 흐름을 인라인 SVG 그림으로 작성 |
| `server-check` | SSH로 원격 서버의 자원·Docker·보안 상태를 읽기 전용으로 점검 |

## 커맨드

| 커맨드 | 용도 |
|---|---|
| `/gh-push` | 현재 프로젝트를 GitHub에 올리고 main으로 푸시 |
| `/new-project-nextjs` | Next.js 프로젝트 생성, 검증, GitHub 업로드 |
| `/new-project-springboot` | Spring Boot 프로젝트 생성, 검증, GitHub 업로드 |

## 플러그인과 MCP

| 이름 | 종류 | 용도 |
|---|---|---|
| `superpowers` | 플러그인 | 브레인스토밍, 계획, TDD, 디버깅, 코드 리뷰 절차 |
| `claude-code-setup` | 플러그인 | 프로젝트에 맞는 hook·스킬·MCP 추천 |
| `context7` | MCP | 라이브러리 최신 공식 문서 조회 |
| `playwright` | MCP | 브라우저를 조작해 화면 동작 확인 |
| `21st` | MCP | UI 컴포넌트·섹션 검색, 생성, 디자인 규칙 검사 |
| Claude Docs, Notion, Google, Gmail | 계정 커넥터 | 같은 계정으로 로그인하면 따라옴 |
