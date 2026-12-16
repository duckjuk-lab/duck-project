-- 알림함 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, email, aud, role, instance_id) values
  ('88888888-8888-8888-8888-888888888888', 'h@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('99999999-9999-9999-9999-999999999999', 'i@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

select set_config('test.user_h', (select user_id::text from public.auth_links where subject = '88888888-8888-8888-8888-888888888888'), true);

-- ── 회원 H 가 문의를 남긴다 ──────────────────────────────
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"88888888-8888-8888-8888-888888888888","role":"authenticated"}', true);
insert into public.support_inquiries (user_id, kind, body)
values (current_setting('test.user_h')::uuid, 'points', '포인트가 안 들어왔어요');

-- ── 운영자가 답한다 ─────────────────────────────────────
reset role;
update public.support_inquiries
   set status = 'answered', answer = '확인해서 넣어 드렸어요', answered_at = now()
 where user_id = current_setting('test.user_h')::uuid;
-- 오래된 알림 (91일 전)
insert into public.inbox_items (user_id, kind, title, body, created_at)
values (current_setting('test.user_h')::uuid, 'notice', '오래된 알림', '안 보여요', now() - interval '91 days');

select is(
  (select count(*) from public.inbox_items where user_id = current_setting('test.user_h')::uuid and title = '문의에 답변했어요'),
  1::bigint, '문의에 답하면 알림함에 한 줄이 생긴다');

-- 같은 문의를 다시 고쳐도 알림은 한 번
update public.support_inquiries set answer = '확인해서 넣어 드렸어요 (수정)'
 where user_id = current_setting('test.user_h')::uuid;
select is(
  (select count(*) from public.inbox_items where title = '문의에 답변했어요'),
  1::bigint, '답변을 고쳐도 알림은 한 번');

-- ── 회원 H ─────────────────────────────────────────────
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"88888888-8888-8888-8888-888888888888","role":"authenticated"}', true);

select is((select count(*) from public.inbox_items), 1::bigint, '90일 안의 자기 알림만 보인다');
select is((select kind from public.inbox_items), 'reward', '포인트 문의 답변은 보상 탭');
select is((select body from public.inbox_items), '확인해서 넣어 드렸어요', '답변 내용이 알림 본문');

select throws_ok(
  $$insert into public.inbox_items (user_id, kind, title, body)
    values (current_setting('test.user_h')::uuid, 'reward', '가짜 보상', '앱이 쓴 알림')$$,
  '42501', null, '앱은 알림을 쓸 수 없다');

-- ── 회원 I 에게는 H 의 알림이 보이지 않는다 ──────────────
select set_config('request.jwt.claims', '{"sub":"99999999-9999-9999-9999-999999999999","role":"authenticated"}', true);
select is((select count(*) from public.inbox_items), 0::bigint, '남의 알림은 보이지 않는다');

select * from finish();
rollback;
