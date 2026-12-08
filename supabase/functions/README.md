# Edge Functions

공급사 계약이 확정되면 추가한다 (S4). 함수 생성: `supabase functions new <이름>`

| 함수 (예정) | 역할 |
| --- | --- |
| `provider-callback` | 광고·오퍼월 콜백 수신. 서명·거래 ID·상태 검증 → `provider_events` 에 기록(provider+event_id UNIQUE) → `private.post_ledger` 로 교환 포인트 지급 |
| `redeem` | `reserved` 교환 건을 공급사에 요청(고유 요청 ID) → `settle_redemption` 으로 성공/실패/불명 확정 |

규칙

- service_role key, 공급사 secret 은 `supabase secrets set` 으로만 넣는다. Git·앱에 넣지 않는다.
- 로컬 비밀값은 `supabase/functions/.env` (gitignore 대상).
- 콜백 재전송·동시 요청에도 같은 결과가 나오도록 idempotency key 를 사용한다.
