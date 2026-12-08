# admin (추후)

초기 운영은 Supabase 콘솔로 한다. 운영자 페이지가 필요해지면 이 폴더에 Next.js / TypeScript 로 만든다.

- 운영자 권한은 서버에서 검증한다. 브라우저에 service_role key 를 두지 않는다.
- 모든 조작은 `public.admin_audit` 에 기록한다.
