-- 1:1 문의 권한 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

insert into auth.users (id, email, aud, role, instance_id) values
  ('55555555-5555-5555-5555-555555555555', 'e@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('66666666-6666-6666-6666-666666666666', 'f@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

-- ── 회원 E ──────────────────────────────────────────────
-- 다른 회원 id 는 RLS 때문에 회원으로는 못 읽으니 미리 읽어 둔다
select set_config('test.other_user', (select user_id::text from public.auth_links where subject = '66666666-6666-6666-6666-666666666666'), true);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"55555555-5555-5555-5555-555555555555","role":"authenticated"}', true);

select lives_ok(
  $$insert into public.support_inquiries (user_id, kind, body)
    select id, 'points', '포인트가 안 들어왔어요' from public.users$$,
  '자기 문의를 남긴다');

select is((select status from public.support_inquiries), 'open', '새 문의는 답변 전');

select throws_ok(
  $$insert into public.support_inquiries (user_id, kind, body)
    select id, 'points', '짧음' from public.users$$,
  '23514', null, '내용은 5자 이상');

select throws_ok(
  $$insert into public.support_inquiries (user_id, kind, body, status, answer, answered_at)
    select id, 'points', '답변을 직접 쓰기', 'answered', '해결', now() from public.users$$,
  '42501', null, '앱은 답변을 쓸 수 없다');

select throws_ok(
  $$update public.support_inquiries set answer = '해결'$$,
  '42501', null, '앱은 문의를 고칠 수 없다');

select throws_ok(
  $$insert into public.support_inquiries (user_id, kind, body)
    select current_setting('test.other_user')::uuid, 'etc', '다른 사람 이름으로'$$,
  '42501', null, '다른 사람 이름으로 남길 수 없다');

-- 하루 10개까지
select lives_ok(
  $$insert into public.support_inquiries (user_id, kind, body)
    select u.id, 'etc', '테스트 문의 ' || g from public.users u, generate_series(1, 9) g$$,
  '하루 10개까지 남긴다');
select throws_ok(
  $$insert into public.support_inquiries (user_id, kind, body)
    select id, 'etc', '열한 번째 문의' from public.users$$,
  'P0001', 'too_many_inquiries', '하루 10개를 넘으면 막는다');

select * from finish();
rollback;
