# Tickets

`docs/tickets/`는 **실행 스펙**의 정본이다. 구현 에이전트(Claude 또는 Codex 등)는 티켓 하나를 기준으로 작업한다.

- 백로그·우선순위·진행 상태는 이슈 트래커에서 관리한다. 착수가 정해진 항목만 여기에 티켓으로 만든다.
- 절차와 역할: [`docs/WORKFLOW.md`](../WORKFLOW.md)
- 개발 규칙: [`AGENTS.md`](../../AGENTS.md)
- 완료 기준·리포트: [`docs/QA_AND_DONE.md`](../QA_AND_DONE.md)

---

## 파일

| 파일 | 용도 |
|---|---|
| `_TEMPLATE.md` | 티켓 양식. 새 티켓은 이 양식을 복사해 만든다 |
| `OrderForm.md` | 구현 에이전트에게 티켓을 지시하는 문구 양식 (티켓 아님) |
| `current/` | 티켓 폴더. 새 티켓은 모두 여기에 만든다 (`request_review.ps1`이 여기서 찾는다) |

## 이름 규칙

```txt
docs/tickets/current/{TICKET-ID}_{snake_case_설명}.md
예: docs/tickets/current/PROJ-123_fix_login_redirect.md
```

ID 형식은 `docs/WORKFLOW.md` 4절.

## 크기

- 하나의 논리적 변경. 보통 1~3개 파일.
- 크면 여러 티켓으로 나눈다.

## 티켓 · 분석 · 스크래치 구분

| 위치 | 내용 |
|---|---|
| `docs/tickets/` | 무엇을, 어디까지, 언제 완료인지 (실행 스펙) |
| `docs/analysis/` | 티켓과 연결된 원인 분석, 구현 리포트, 리뷰 |
| `docs/scratch/` | 임시 조사 노트 (정본 아님) |
