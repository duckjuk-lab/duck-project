-- 토스 로그인 연결 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, email, aud, role, instance_id) values
  ('7055aaaa-1111-1111-1111-111111111111', 'toss-1001@toss.invalid', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('7055bbbb-1111-1111-1111-111111111111', 'toss-1002@toss.invalid', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

select is(
  public.link_toss_user('7055aaaa-1111-1111-1111-111111111111', '1001'),
  (select user_id from public.auth_links where provider = 'supabase' and subject = '7055aaaa-1111-1111-1111-111111111111'),
  '토스 userKey 를 가입 트리거가 만든 회원에 잇는다'
);
select lives_ok(
  $$select public.link_toss_user('7055aaaa-1111-1111-1111-111111111111', '1001')$$,
  '다시 로그인해도 같은 회원 (멱등)'
);
select throws_ok(
  $$select public.link_toss_user('7055bbbb-1111-1111-1111-111111111111', '1001')$$,
  'P0001', 'toss_key_linked_elsewhere',
  '같은 userKey 를 다른 회원에 잇지 않는다'
);
select throws_ok(
  $$select public.link_toss_user('7055bbbb-1111-1111-1111-111111111111', 'abc')$$,
  'P0001', 'invalid_user_key',
  'userKey 는 숫자만'
);

insert into auth.sessions (id, user_id) values ('5e550000-1111-1111-1111-111111111111', '7055aaaa-1111-1111-1111-111111111111');
select is(public.end_toss_sessions('1001'), 1, '연결 끊기는 그 회원의 세션을 지운다');
select is(public.end_toss_sessions('9999'), 0, '모르는 userKey 는 아무것도 지우지 않는다');

set local role authenticated;
select throws_ok(
  $$select public.link_toss_user('7055bbbb-1111-1111-1111-111111111111', '1002')$$,
  '42501', null,
  '앱(authenticated)은 직접 부를 수 없다'
);

select * from finish();
rollback;
