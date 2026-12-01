# harness

**티켓 기반으로 AI 코딩 에이전트(Claude Code, Codex)와 함께 개발할 때 쓰는 AI Development Harness**.

장기 운영 중인 개인 서비스에서 실제로 쓰던 하네스에서 프로젝트 고유 내용(아키텍처, 배포, 트래커 연동)을 걷어내고, 다른 레포에 그대로 가져다 쓸 수 있게 정리한 템플릿이다.
회사 프로젝트, SI 프로젝트처럼 **이슈 트래커(Jira·Redmine 등)에 티켓이 있고, 브랜치·PR·리뷰·배포 절차가 있는 환경**을 전제로 한다.

```text
트래커 등록 → 티켓화 → 착수 보고 → [Human Checkpoint] → 구현·검증 → 리포트
  → 독립 리뷰(헤드리스 Claude) → PR → [Human] 머지·배포·검수 → Done
```

> 경량판: 티켓·PR 체계가 과한 1인 작업, 프로토타입, 시간이 정해진 과제에는 [harness-light](https://github.com/SungBaeHan/harness-light)를 쓴다.

---

## harness vs harness-light

| | harness-light | harness |
| --- | --- | --- |
| 작업 단위 | 요구사항 원문 1개 (`task/ORIGINAL_TASK.md`) | 트래커 이슈 1개 = 티켓 1개 = 브랜치 1개 = PR 1개 |
| 문서 | 3개 | 규칙 4개 + 티켓/리포트 양식 + 스크립트 2개 |
| 리뷰 | 같은 세션의 자기 리뷰 | **구현과 독립된 헤드리스 Claude 세션** |
| 완료 기준 | 로컬 실행 결과 | 로컬 검증 + 독립 리뷰 + 배포 환경 확인 |
| 멀티 에이전트 | — | Claude(분석·티켓·Git) + 구현 에이전트(Claude 또는 Codex) |
| 맞는 곳 | 1인 개발, PoC, 코딩 과제 | 회사·SI 프로젝트, 장기 운영 서비스 |

---

## 구성

```text
CLAUDE.md                     Claude 진입점: 프로젝트 맥락, 역할, 작업 방식
AGENTS.md                     모든 에이전트 공통 규칙 (Codex는 자동으로 읽음)
docs/
  SSOT.md                     레포 구조·배포·문서 지도 (프로젝트별로 채움)
  WORKFLOW.md                 티켓 생명주기, 역할 분담, 티켓 ID 규칙
  QA_AND_DONE.md              완료 기준(DoD), 리포트·리뷰 형식
  tickets/
    README.md                 티켓 폴더 규칙
    _TEMPLATE.md              티켓 양식
    OrderForm.md              에이전트에게 지시하는 문구 양식
    current/                  티켓 파일 위치
  analysis/
    README.md                 리포트·리뷰 위치
scripts/
  request_review.ps1          헤드리스 Claude 독립 리뷰 실행
  run_codex.ps1               Codex 착수·구현 실행 (선택)
```

규칙은 한 곳에만 둔다. 같은 규칙이 여러 문서에 있으면 고칠 때 어긋난다.

---

## 새 프로젝트에 적용하기

### 1. 복사

```bash
git clone --depth 1 https://github.com/SungBaeHan/harness.git /tmp/harness
cd {프로젝트 루트}
cp -rn /tmp/harness/{CLAUDE.md,AGENTS.md,docs,scripts} .
cat /tmp/harness/.gitignore >> .gitignore
```

PowerShell:

```powershell
git clone --depth 1 https://github.com/SungBaeHan/harness.git $env:TEMP\harness
Copy-Item $env:TEMP\harness\CLAUDE.md, $env:TEMP\harness\AGENTS.md, $env:TEMP\harness\docs, $env:TEMP\harness\scripts -Destination . -Recurse
Get-Content $env:TEMP\harness\.gitignore | Add-Content .gitignore
```

이미 `CLAUDE.md`·`AGENTS.md`·`docs/`가 있으면 덮어쓰지 말고 내용을 합친다.

### 2. 프로젝트에 맞게 채우기

`<!-- HARNESS: ... -->` 표시가 있는 곳만 고치면 된다.

```powershell
Select-String -Path *.md,docs\*.md,docs\tickets\*.md,scripts\*.ps1 -Pattern 'HARNESS:'
```

| 파일 | 채울 것 |
| --- | --- |
| `CLAUDE.md` | 프로젝트 이름, 스택, 현재 단계·제약 |
| `AGENTS.md` §1, §4, §5 | 브랜치 규칙, 목표 아키텍처, 보안 규정 |
| `docs/SSOT.md` | 레포 구조, 배포, 함께 바뀌는 것 (Claude에게 분석시켜 초안 작성) |
| `docs/WORKFLOW.md` | 쓰는 트래커, 상태 이름, 티켓 접두어 |
| `docs/QA_AND_DONE.md` §1.2 | 배포·검수 환경 (고객사 UAT 등) |
| `scripts/request_review.ps1` | 리뷰어가 실행해도 되는 테스트 명령 |

`SSOT.md`는 Claude에게 맡기면 빠르다.

```text
레포를 분석해서 docs/SSOT.md 2~6절을 채워줘. 코드에 실제로 있는 것만 적고, 모르는 건 6절에 적어.
```

### 3. 티켓 하나로 시작

```text
트래커 PROJ-123 내용을 바탕으로 docs/tickets/_TEMPLATE.md 양식에 맞춰 티켓을 작성해줘.
```

이후 문구는 [`docs/tickets/OrderForm.md`](docs/tickets/OrderForm.md)에 있다.

---

## 스크립트

Windows PowerShell 5.1 기준이다. 파일은 UTF-8 **BOM 포함**으로 저장되어 있다(5.1은 BOM이 없으면 한글을 CP949로 읽는다). 편집기 설정 때문에 BOM이 빠지지 않게 주의한다.

### `request_review.ps1` — 독립 리뷰

```powershell
scripts\request_review.ps1 PROJ-123                       # 기준 브랜치 main
scripts\request_review.ps1 PROJ-123 -BaseBranch develop   # 기준 브랜치 지정
$env:HARNESS_BASE_BRANCH = 'develop'                      # 또는 환경변수로
```

- `docs/tickets/current/{ID}_*.md`, `docs/analysis/{ID}_report.md`가 있어야 한다.
- `claude -p`를 `dontAsk` 권한 모드로 띄운다. 허용 도구는 읽기, `git diff/status/log`, 리뷰 파일 쓰기뿐이다. `.env`·키 파일 읽기와 커밋·push·체크아웃은 막는다.
- 결과: `docs/analysis/{ID}_review.md`, `.claude-status/{ID}.review.done`(JSON, `conclusion`: `passed` | `needs_changes` | `failed`), `.claude-status/{ID}.review.log`, Windows 토스트 알림.
- 메인 Claude 세션은 `.review.done` 파일이 생기는 것을 백그라운드로 기다렸다가 결과를 읽는다.
- 리뷰어는 트래커를 건드리지 않는다. 상태 변경은 메인 세션이나 사람이 한다.

### `run_codex.ps1` — Codex 실행 (선택)

```powershell
scripts\run_codex.ps1 -TicketId PROJ-123 -Mode kickoff -PromptFile tmp\kickoff.txt
scripts\run_codex.ps1 -TicketId PROJ-123 -Mode implement -SessionId {세션ID} -PromptFile tmp\impl.txt
```

- `kickoff`는 읽기 전용 샌드박스로 착수 보고만 받는다.
- `implement`는 같은 세션을 이어 구현하고, 리포트가 생기면 `request_review.ps1`을 자동으로 호출한다.
- Codex를 쓸 수 없는 환경이면 이 스크립트는 지워도 된다. 나머지 흐름은 Claude만으로 동작한다.

### 티켓 ID 형식

스크립트는 `^[A-Z][A-Z0-9]*(?:-[A-Za-z0-9]+)*-[0-9]+$`만 받는다. Jira 키(`PROJ-123`)나 접두어 방식(`BUG-12`)은 그대로 된다. Redmine처럼 숫자만 있는 경우 `RM-123`처럼 접두어를 붙인다.

---

## 설계 관점

| 선택 | 이유 |
| --- | --- |
| **티켓 파일을 레포 안에** | 트래커 본문은 사람용이라 모호하다. AI가 읽는 실행 스펙(Scope, Acceptance Criteria, Verification)은 코드와 같이 버전 관리해야 리뷰어가 같은 기준으로 판단할 수 있다. |
| **착수 보고 후 승인** | 방향이 틀렸을 때 비용이 가장 큰 시점이 구현 직전이다. 사람의 확인은 여기에 집중한다. |
| **리뷰는 다른 세션이** | 구현한 세션은 자기 판단을 다시 통과시키는 경향이 있다. 맥락을 공유하지 않는 헤드리스 세션이 티켓·리포트·diff만 보고 판단한다. |
| **리뷰어 권한 최소화** | 리뷰어는 리뷰 파일 하나만 쓸 수 있다. 코드·Git·트래커를 바꾸지 못하게 해야 자동 실행해도 안전하다. |
| **완료는 배포 환경에서** | 로컬 성공 ≠ 완료. 구현 완료(에이전트 판정)와 티켓 완료(사람 판정)를 나눈다. |
| **Git은 Claude, 구현은 누구든** | 샌드박스 에이전트는 `.git` 쓰기가 막히는 경우가 많다. 커밋·PR 책임을 한 곳에 둔다. |
| **트래커는 교체 가능하게** | 회사·고객사마다 트래커가 다르고 권한 정책도 다르다. 트래커 쓰기를 스크립트에서 빼고 절차 문서에만 둔다. |

---

## License

[MIT](LICENSE)
