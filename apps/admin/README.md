# 운영 CMS (apps/admin)

하나의 CMS 에서 회사의 모든 서비스를 운영한다. 기획: 운영용 CMS 기획 초안 (2026-12-18).
왼쪽 메뉴는 앱 사용자 여정 7단계, 단계 페이지는 위쪽 지표 · 아래쪽 운영 도구.

## 원칙

- 운영자 권한은 서버에서 확인한다 (`src/lib/auth.ts`). 브라우저에는 service_role key 를 두지 않는다.
- 데이터를 바꾸는 일은 모두 서버 액션에서 하고 `public.admin_audit` 에 남긴다 (`src/lib/audit.ts`).
- 새 서비스는 `src/lib/services.ts` 에 한 줄 더하고 `<PREFIX>_SUPABASE_URL`, `<PREFIX>_SUPABASE_SERVICE_ROLE_KEY` 를 넣는다.

## 처음 띄우기

1. `.env.example` 을 `.env.local` 로 복사해 채운다.
2. Supabase Auth → Google 을 켜고, Redirect URL 에 `http://localhost:3100/auth/callback` (배포 주소도) 을 넣는다.
3. 마이그레이션을 올린다 (`supabase db push`).
4. `pnpm --filter @dukbune/admin dev` → http://localhost:3100 에서 구글로 한 번 로그인한다.
5. `supabase/snippets/admin_members.sql` 로 첫 대표(owner)를 넣는다. 그 뒤로는 "관리자·권한" 화면에서 추가한다.

## 1단계 범위

여정 한눈에(오늘 처리할 일), 교환 검토·상품, 고객센터, 회원 조회·상세(여정·이용 제한), 포인트 지급·차감,
퀴즈, 룰렛 확률 예약, 공지, 운영자·기능 스위치·감사 로그.
단계별 전환 지표는 앱 이벤트 기록 규칙이 정해진 뒤(2단계) 채운다.
