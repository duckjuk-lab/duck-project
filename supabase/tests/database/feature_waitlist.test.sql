-- "되면 알려주세요" 신청 권한 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, email, aud, role, instance_id) values
  ('33333333-3333-3333-3333-333333333333', 'c@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('44444444-4444-4444-4444-444444444444', 'd@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

-- ── 회원 C ──────────────────────────────────────────────
-- 다른 회원 id 는 RLS 때문에 회원으로는 못 읽으니 미리 읽어 둔다
select set_config('test.other_user', (select user_id::text from public.auth_links where subject = '44444444-4444-4444-4444-444444444444'), true);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated"}', true);

select lives_ok(
  $$insert into public.feature_waitlist (user_id, feature)
    select id, 'shopping_cashback' from public.users$$,
  '자기 신청을 남긴다');

select throws_ok(
  $$insert into public.feature_waitlist (user_id, feature)
    select id, 'shopping_cashback' from public.users$$,
  '23505', null, '같은 기능은 한 번만 센다');

select throws_ok(
  $$insert into public.feature_waitlist (user_id, feature)
    select id, 'anything' from public.users$$,
  '23514', null, '정해진 기능만 신청할 수 있다');

select throws_ok(
  $$insert into public.feature_waitlist (user_id, feature)
    values (current_setting('test.other_user')::uuid, 'shopping_cashback')$$,
  '42501', null, '다른 사람 이름으로 신청할 수 없다');

-- ── 회원 D: C 의 신청은 보이지 않는다 ─────────────────────
select set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444444","role":"authenticated"}', true);
select is((select count(*) from public.feature_waitlist), 0::bigint, '남의 신청은 보이지 않는다');

-- ── 운영자(postgres)는 전체 수를 본다 ─────────────────────
reset role;
select is(
  (select count(*) from public.feature_waitlist where feature = 'shopping_cashback'),
  1::bigint, '운영자는 신청 수를 센다');

select * from finish();
rollback;
