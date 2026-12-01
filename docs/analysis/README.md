# Analysis

티켓 실행 결과물을 두는 단일 위치다.

| 파일 | 언제 | 누가 | 필수 |
|---|---|---|---|
| `{TICKET-ID}_{설명}_analysis.md` | 구현 전 원인 분석·설계 메모 | 누구나 | 선택 |
| `{TICKET-ID}_report.md` | 구현 후 | 구현 에이전트 | **필수** |
| `{TICKET-ID}_review.md` | 리포트 후 | 헤드리스 리뷰어 | **필수** |

형식과 완료 기준은 [`docs/QA_AND_DONE.md`](../QA_AND_DONE.md)에만 있다. 여기서 반복하지 않는다.

```txt
Ticket → Implementation → Report → Review → Release Verified → Done
```
