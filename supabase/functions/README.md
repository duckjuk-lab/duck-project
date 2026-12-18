# Edge Functions

공급사 계약이 확정되면 추가한다 (S4). 함수 생성: `supabase functions new <이름>`

| 함수 | 역할 |
| --- | --- |
| `toss-login` | 앱인토스 `appLogin()` 인가 코드 → (mTLS) generate-token → login-me 의 `userKey` → Supabase 사용자(`toss-<userKey>@toss.invalid`) 만들기·찾기 → `link_toss_user` → magic link 로 세션 발급. 토스 개인정보는 받지 않는다 |
| `toss-unlink` | 토스 "연결 끊기" 콜백(Basic 인증, GET 쿼리·POST JSON). `end_toss_sessions` 로 그 회원의 세션만 지운다 |
| `provider-callback` | 광고·오퍼월 콜백 수신. 서명·거래 ID·상태 검증 → `provider_events` 에 기록(provider+event_id UNIQUE) → `private.post_ledger` 로 교환 포인트 지급 |
| `redeem` | `reserved` 교환 건을 공급사에 요청(고유 요청 ID) → `settle_redemption` 으로 성공/실패/불명 확정 |

토스 함수 비밀값: `TOSS_MTLS_CERT`, `TOSS_MTLS_KEY`(콘솔 > 개발 > mTLS 인증서, PEM 원문), `TOSS_UNLINK_BASIC_AUTH`(콘솔 콜백 설정의 Basic 값). 두 함수는 토스가 부르므로 `verify_jwt = false`(config.jsonc) 이고, 각자 인가 코드·Basic 인증을 직접 확인한다.
순수 로직(`*/handler.ts`, `_shared/toss.ts`)은 `pnpm test:functions` 로 Node 에서 테스트한다. Deno 실행부(`index.ts`)까지는 가짜 토스 서버를 두고 로컬 스택에서 확인한다(`scripts/toss-local/README.md`). mTLS 인증서만은 샌드박스에서 확인한다.

규칙

- service_role key, 공급사 secret 은 `supabase secrets set` 으로만 넣는다. Git·앱에 넣지 않는다.
- 로컬 비밀값은 `supabase/functions/.env` (gitignore 대상).
- 콜백 재전송·동시 요청에도 같은 결과가 나오도록 idempotency key 를 사용한다.
