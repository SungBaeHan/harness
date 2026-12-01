# WORKFLOW — 티켓 생명주기와 역할 분담

> 백로그 등록부터 운영 반영까지의 절차. 개발 규칙은 [`AGENTS.md`](../AGENTS.md),
> 완료 기준은 [`QA_AND_DONE.md`](QA_AND_DONE.md)를 따른다.
> 역할 분담(R&R)은 실제로 진행하면서 계속 다듬는다.

---

## 1. 정본의 위치

| 대상 | 정본 | 비고 |
|---|---|---|
| 백로그 목록, 우선순위, 진행 상태 | **이슈 트래커** | Jira, Redmine, Notion, GitHub Issues 등 |
| 실행 스펙 (무엇을, 어디까지, 완료 조건) | **`docs/tickets/current/`** | 구현 에이전트가 읽는 문서 |
| 구현 결과와 검증 기록 | **`docs/analysis/{TICKET-ID}_report.md`** | |
| 독립 리뷰 결과 | **`docs/analysis/{TICKET-ID}_review.md`** | `scripts/request_review.ps1`이 생성 |

<!-- HARNESS: 쓰는 트래커와 보드 위치를 적는다. 예: "Jira 프로젝트 PROJ, 보드 '개발'" -->

트래커는 "무엇을 언제 할지", 티켓 파일은 "AI가 정확히 무엇을 할지"를 담는다.
트래커 카드에는 티켓 파일 경로를, 티켓 파일에는 트래커 링크를 남겨 서로 찾을 수 있게 한다.

---

## 2. 역할

| 역할 | 맡는 일 |
|---|---|
| **사용자** | 우선순위 확정, 티켓화 여부 결정, 기능 범위 결정, 착수 승인, 운영·검수 환경 최종 검증, 머지 결정 |
| **Claude** (분석·티켓·Git) | 현황 분석, 트래커 백로그 정리, 티켓 작성, 브랜치·커밋·push·PR, 리뷰 결과의 트래커 반영 |
| **구현 에이전트** (Claude 또는 Codex 등) | 티켓 기준 구현, 검증 실행, 리포트 작성 |
| **리뷰어** (헤드리스 Claude) | 구현과 독립된 세션에서 리뷰, `_review.md` 작성. 코드·Git·트래커는 건드리지 않음 |

- 구현 담당은 티켓마다 사용자가 정한다. 기본 원칙: 판단이 많이 필요한 작업은 Claude, 명세가 확정된 정형 구현은 Codex(쓸 수 있는 환경이라면).
- Claude가 구현까지 맡은 티켓은 같은 세션에서 리뷰하지 않는다. 헤드리스 리뷰 또는 사용자 리뷰로 견제한다.

---

## 3. 단계

| 단계 | 하는 일 | 담당 | 트래커 상태(예시) |
|---|---|---|---|
| 1. 등록 | 문제·요구를 트래커에 등록 (근거, 완료 기준 요약) | Claude 제안 → 사용자 확정 | To Do |
| 2. 티켓화 | `docs/tickets/current/`에 실행 스펙 작성(`_TEMPLATE.md`), 구현 담당 지정 | Claude 작성 → 사용자 승인 | Assigned |
| 3. 착수 보고 | 원인 분석·수정 파일·구현 계획 보고 | 구현 에이전트 → 사용자 승인 | In Progress |
| 4. 구현·검증 | 티켓 범위 내 구현, Verification 실행 | 구현 에이전트 | In Progress |
| 5. 리포트·리뷰 요청 | `_report.md` 작성 후 `scripts/request_review.ps1 {TICKET-ID}` 실행 | 구현 에이전트 / Claude | In Progress |
| 6. 독립 리뷰 | 헤드리스 Claude가 `_review.md` 작성, Windows 알림 | 리뷰어 | 통과 시 Claude가 Dev Done으로 변경 |
| 7. 머지·배포·검증 | 사용자가 머지, 검수·운영 환경에 반영하고 실제로 확인. 리포트에 `Release Verified: YES` | 사용자 | Done |

<!-- HARNESS: 트래커의 실제 상태 이름으로 바꾼다. -->

- 리뷰 결과의 트래커 반영은 메인 Claude 세션이 한다(트래커 연동이 없으면 사용자가 한다).
  헤드리스 리뷰어에 트래커 쓰기 권한을 주지 않는 것이 기본이다. 회사 트래커는 권한·감사 정책이 있는 경우가 많다.
- Claude는 터미널에서 리뷰 스크립트를 실행하고, `.claude-status/{TICKET-ID}.review.done` 파일 생성을 백그라운드로 감시해 완료를 인지한다.
- 범위가 커서 판단이 필요한 항목은 '장기검토'로 둔다.
- 티켓은 등록 직후가 아니라 실제로 착수할 때 만든다.
- 기본은 트래커 카드 1장 = 티켓 1개다. 프론트·백엔드가 함께 바뀌어도 한 티켓으로 처리한다.

### 3.1 Codex를 구현 에이전트로 쓸 때 (선택)

1. Claude가 티켓을 쓴 뒤 착수 프롬프트 파일을 만들고 실행한다:
   `scripts/run_codex.ps1 -TicketId {ID} -Mode kickoff -PromptFile {프롬프트}` (읽기 전용 샌드박스)
2. 사용자가 착수 보고를 승인하면 같은 Codex 세션을 이어 구현한다:
   `scripts/run_codex.ps1 -TicketId {ID} -Mode implement -SessionId {세션 ID} -PromptFile {프롬프트}`
3. 구현이 성공하고 리포트가 있으면 `run_codex.ps1`이 `request_review.ps1`을 자동으로 호출한다.
4. Codex는 `.git`에 쓰지 않는다. 브랜치·커밋·PR은 Claude가 맡는다.

Codex를 쓸 수 없는 환경(사내 정책, 고객사 보안 등)이면 이 절은 건너뛰고 Claude가 구현한다.

---

## 4. 티켓 ID와 파일명

- ID는 트래커의 키를 그대로 쓴다. 예: Jira `PROJ-123`, 접두어 방식 `BUG-12`, `SEC-3`, 영역 포함 `BUG-Login-5`.
  - 스크립트가 받는 ID 형식: 대문자로 시작하는 접두어 + `-숫자`로 끝남 (`^[A-Z][A-Z0-9]*(?:-[A-Za-z0-9]+)*-[0-9]+$`)
  - Redmine `#123`처럼 숫자만 있는 트래커는 접두어를 붙여 쓴다. 예: `RM-123`
  - 같은 ID를 두 번 쓰지 않는다.
- 접두어 방식을 쓸 때 권장 목록: `BUG`, `FEAT`, `SEC`, `PERF`, `DEBT`, `UX`, `INFRA`, `DOCS`
  <!-- HARNESS: 프로젝트에서 쓰는 접두어를 확정한다. -->
- 티켓 파일: `docs/tickets/current/{TICKET-ID}_{snake_case_설명}.md`
- 리포트 파일: `docs/analysis/{TICKET-ID}_report.md`
- 구분자: ID 안은 하이픈, ID와 설명 사이는 언더스코어, 공백 금지

---

## 5. 구현 에이전트에게 지시하는 법

[`docs/tickets/OrderForm.md`](tickets/OrderForm.md)의 양식을 쓴다. Claude와 Codex 모두 같은 양식이다.
