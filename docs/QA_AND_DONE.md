# QA_AND_DONE — 완료 기준과 리포트 형식

> 이 문서는 **언제 끝났다고 하는가**와 **리포트에 무엇을 쓰는가**만 정한다.
> 티켓 절차·역할 분담은 [`WORKFLOW.md`](WORKFLOW.md), 개발 규칙은 [`AGENTS.md`](../AGENTS.md)를 따른다.

---

## 1. 완료 기준 (DoD)

완료는 두 단계로 판정한다.

### 1.1 구현 완료 (Implementation Done) — 구현 에이전트가 판정

- [ ] Acceptance Criteria를 모두 충족한다
- [ ] 티켓의 Verification 단계를 모두 실행했고, 결과가 기대와 일치한다
- [ ] 핵심 사용자 흐름이 동작하고, 관련 기능에 회귀가 없다
- [ ] 티켓 Scope(Allowed) 안에서만 수정했다. 범위 밖 리팩터링·의도하지 않은 부수효과가 없다
- [ ] 리포트를 규칙대로 작성했다 (2절 위치·이름, 3절 형식)

모두 충족하면 리포트에 `Implementation Done: YES`를 적는다.

### 1.2 티켓 완료 (Ticket Done) — 사용자가 판정

- [ ] 독립 리뷰(`_review.md`)가 통과했다
- [ ] 정해진 배포 절차로 검수·운영 환경에 반영했다
- [ ] 그 환경에서 실제로 동작과 UI/UX를 확인했다
- [ ] 머지를 승인했다

<!-- HARNESS: 배포 대상 환경과 검수 절차(고객사 UAT 등)를 적는다. -->

모두 충족하면 리포트의 Final Status를 갱신한다.

> **배포 환경에서 확인(Release Verified)하기 전에는 티켓이 끝나지 않는다.** 로컬 성공 ≠ 완료.

### 1.3 검증 원칙

- "맞아 보인다"는 검증이 아니다. 정해진 단계를 실제로 실행하고 결과를 확인한다.
- 결과는 단계별로 PASS / FAIL로 리포트에 남긴다. 실행하지 못한 단계는 NOT RUN과 그 이유를 적는다.

```text
Generated ≠ Implemented ≠ Verified
Executed + Expected Result Observed = Verified
```

---

## 2. 리포트 위치·이름

- 위치: `docs/analysis/`
- 이름: `{TICKET-ID}_report.md` (스크립트가 이 이름으로 찾는다)
- 1 티켓 = 1 리포트. 리포트가 없으면 티켓은 완료가 아니다.

---

## 3. 리포트 형식

아래 섹션을 모두 포함한다.

```md
# {TICKET-ID} Report

## Summary
- 무엇을 구현했는가
- 왜 필요했는가

## Files Changed
- `path/to/file` — 변경 내용 한 줄

## Implementation Details
- 핵심 로직 변경, 중요한 결정

## Verification
### Case 1: {시나리오}
- 실행한 내용:
- result: PASS

## Regression Check
- 기존 기능이 깨지지 않았음을 확인한 내용

## Risks / Notes
- 엣지 케이스, 알려진 한계

## Completion Status
- Implementation Done: YES
- Release Verified: PENDING

## Final Status (사용자가 배포 환경 검증 후 갱신)
- Release Verified: YES
- Ticket Done: YES
```

---

## 4. 리뷰 형식

`scripts/request_review.ps1`이 헤드리스 Claude에게 아래 형식으로 `docs/analysis/{TICKET-ID}_review.md`를 쓰게 한다.
스크립트는 `## Conclusion` 아래 `- 통과` 줄이 있으면 통과로 판정한다.

```md
# {TICKET-ID} Review

## Conclusion
- 통과 | 수정 필요

## Findings
- 없음 | 심각도와 근거

## Verification Review
- 리포트의 Verification 근거 검토 결과
```
