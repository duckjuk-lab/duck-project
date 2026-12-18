-- 운영용 CMS RPC 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(9);

insert into auth.users (id, email, aud, role, instance_id) values
  ('ad000000-1111-1111-1111-111111111111', 'member.one@example.com', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

create temp table t_user as
  select user_id as id from public.auth_links
   where provider = 'supabase' and subject = 'ad000000-1111-1111-1111-111111111111';

select is(
  (select user_id from public.admin_find_users('member.one') limit 1),
  (select id from t_user),
  '이메일 앞부분으로 찾는다'
);
select is(
  (select email from public.admin_find_users((select id::text from t_user))),
  'member.one@example.com',
  '회원 ID 로 찾고 이메일을 함께 준다'
);
select is(
  (select count(*)::int from public.admin_find_users('%')),
  0,
  '와일드카드만으로는 모두 나오지 않는다'
);

select is(
  (public.admin_adjust_points((select id from t_user), 300, '문의 보상', 'test-key-0000000001')).balance_after,
  300::bigint,
  '포인트를 지급한다'
);
select is(
  (public.admin_adjust_points((select id from t_user), 300, '문의 보상', 'test-key-0000000001')).balance_after,
  300::bigint,
  '같은 키는 한 번만 지급한다'
);
select is(
  (select source from public.wallet_ledger where idempotency_key = 'admin:test-key-0000000001'),
  'admin',
  '원장에 admin 으로 남는다'
);
select throws_ok(
  $$select public.admin_adjust_points((select id from t_user), -500, '잘못 지급', 'test-key-0000000002')$$,
  'P0001', 'insufficient_balance',
  '잔액보다 많이 차감하지 않는다'
);
select throws_ok(
  $$select public.admin_adjust_points((select id from t_user), 10, ' ', 'test-key-0000000003')$$,
  '22023', 'reason_required',
  '사유 없이는 바꾸지 않는다'
);

grant select on t_user to authenticated;
set local role authenticated;
select throws_ok(
  $$select public.admin_find_users('member')$$,
  '42501', null,
  '앱(authenticated)은 부를 수 없다'
);

select * from finish();
rollback;
