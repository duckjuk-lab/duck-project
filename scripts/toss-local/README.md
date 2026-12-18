# 토스 로그인 로컬 확인

토스 계정 없이 `toss-login`·`toss-unlink` 가 실제 Supabase 로컬 스택에서 세션을 만들고 지우는지 확인한다.
토스 파트너 API 만 `fake-toss.mjs` 로 바꾼다 (mTLS 인증서는 확인하지 못한다).

```bash
supabase start            # edge_runtime 켜짐 (CLI 3.7.0 이상)
node scripts/toss-local/fake-toss.mjs   # 다른 터미널, 54399 포트
printf 'TOSS_API_BASE=http://host.docker.internal:54399\nTOSS_UNLINK_BASIC_AUTH=%s\n' "$(printf 'toss:local-check' | base64)" > /tmp/toss-local.env
supabase functions serve --env-file /tmp/toss-local.env   # 다른 터미널
node scripts/toss-local/check.mjs "$(supabase status -o json | jq -r .ANON_KEY)" "$(printf 'toss:local-check' | base64)"
```

가짜 서버는 인가 코드 `ok-<숫자>` 만 받고(그 숫자가 userKey), 그 밖의 코드는 `invalid_grant` 로 답한다.
`TOSS_API_BASE` 는 로컬 확인용이다. 배포한 함수에는 넣지 않는다 (없으면 실제 토스 주소 + mTLS 인증서 필수).
