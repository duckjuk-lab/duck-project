-- 모은 포인트 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, email, aud, role, instance_id) values
  ('bbbbbbbb-1111-1111-1111-111111111111', 'k@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('bbbbbbbb-2222-2222-2222-222222222222', 'l@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

select set_config('test.user_k', (select user_id::text from public.auth_links where subject = 'bbbbbbbb-1111-1111-1111-111111111111'), true);
select set_config('test.user_l', (select user_id::text from public.auth_links where subject = 'bbbbbbbb-2222-2222-2222-222222222222'), true);

-- 서버가 쓰는 원장 (K: 적립 1 + 3000, 사용 -4700, 교환 취소 +4700 / L: 적립 500)
insert into public.wallet_ledger (user_id, currency, delta, balance_after, source, idempotency_key) values
  (current_setting('test.user_k')::uuid, 'point', 1, 1, 'mission', 'k1'),
  (current_setting('test.user_k')::uuid, 'point', 3000, 3001, 'provider', 'k2'),
  (current_setting('test.user_k')::uuid, 'point', -2000, 1001, 'redemption', 'k3'),
  (current_setting('test.user_k')::uuid, 'point', 2000, 3001, 'redemption_refund', 'k4'),
  (current_setting('test.user_k')::uuid, 'care', 10, 10, 'mission', 'k5'),
  (current_setting('test.user_l')::uuid, 'point', 500, 500, 'mission', 'l1');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"bbbbbbbb-1111-1111-1111-111111111111","role":"authenticated"}', true);
select is(public.my_earned_points(), 3001::bigint, '포인트 적립만 더하고 사용·교환 취소·먹이는 뺀다');

select set_config('request.jwt.claims', '{"sub":"bbbbbbbb-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is(public.my_earned_points(), 500::bigint, '자기 원장만 더한다');

reset role;
set local role anon;
select throws_ok('select public.my_earned_points()', '42501', null, '로그인 안 하면 부를 수 없다');

select * from finish();
rollback;
