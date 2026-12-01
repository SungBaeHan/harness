구현 에이전트(Claude 또는 Codex)에게 티켓을 지시할 때 쓰는 문구 양식이다. 티켓 파일이 아니다.

---

### 티켓 작성 (Claude)

```txt
트래커 {이슈 키/URL} 내용을 바탕으로 docs/tickets/_TEMPLATE.md 양식에 맞춰
docs/tickets/current/{TICKET-ID}_{설명}.md 티켓을 작성해줘.
Scope와 Verification은 코드를 확인하고 구체적으로 적고, 모르는 부분은 나에게 물어봐.
```

---

### 착수 (착수 보고까지만)

```txt
AGENTS.md 규칙에 따라 아래 티켓을 진행해줘.
docs/tickets/current/{TICKET-ID}_{설명}.md

먼저 착수 보고(원인 분석, 수정할 파일, 구현 계획)만 하고, 내가 승인하면 구현해.
```

---

### 승인 후 구현

```txt
계획대로 구현해줘. 끝나면 티켓의 Verification을 실행하고,
docs/analysis/{TICKET-ID}_report.md 리포트까지 작성해줘.
리포트를 쓰면 터미널에서 scripts/request_review.ps1 {TICKET-ID} 를 실행하고
.claude-status/{TICKET-ID}.review.done 이 생기면 결과를 알려줘.
```

---

### 리뷰 결과 반영

```txt
docs/analysis/{TICKET-ID}_review.md 를 읽고,
수정 필요면 Findings를 고친 뒤 리포트를 갱신하고 리뷰를 다시 요청해.
통과면 커밋·push·PR까지 진행하고 트래커 상태를 바꿔줘.
```

---

### 수동 리뷰 요청 (스크립트를 못 쓸 때, 구현자와 다른 세션에서)

```txt
docs/tickets/current/{TICKET-ID}_{설명}.md 티켓의 구현을 리뷰해줘.
브랜치: {브랜치명}
리포트: docs/analysis/{TICKET-ID}_report.md
티켓 범위·AGENTS.md 규칙 위반 여부와 Acceptance Criteria 충족 여부를 확인하고,
docs/QA_AND_DONE.md 4절 형식으로 docs/analysis/{TICKET-ID}_review.md 를 작성해줘.
```
