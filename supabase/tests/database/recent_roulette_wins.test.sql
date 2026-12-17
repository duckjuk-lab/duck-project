-- 룰렛 최근 당첨 소식 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(4);

insert into auth.users (id, email, aud, role, instance_id) values
  ('dddddddd-1111-1111-1111-111111111111', 'n@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('dddddddd-2222-2222-2222-222222222222', 'o@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

select set_config('test.user_n', (select user_id::text from public.auth_links where subject = 'dddddddd-1111-1111-1111-111111111111'), true);

insert into public.wallet_ledger (user_id, currency, delta, balance_after, source, idempotency_key, created_at) values
  (current_setting('test.user_n')::uuid, 'point', 50, 50, 'roulette', 'r1', now() - interval '1 hour'),
  (current_setting('test.user_n')::uuid, 'point', 2, 52, 'roulette', 'r2', now()),
  (current_setting('test.user_n')::uuid, 'point', 50, 102, 'roulette', 'r3', now() - interval '8 days'),
  (current_setting('test.user_n')::uuid, 'point', 3000, 3102, 'provider', 'r4', now());

-- 다른 사람(O)으로 본다
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"dddddddd-2222-2222-2222-222222222222","role":"authenticated"}', true);

select is((select count(*) from public.recent_roulette_wins()), 1::bigint, '최근 7일 룰렛 큰 당첨만 (작은 당첨·오래된 것·다른 적립 제외)');
select is((select points from public.recent_roulette_wins()), 50::bigint, '얼마 받았는지');
select is(
  (select count(*) from pg_proc p, unnest(p.proargnames) as n(name)
    where p.proname = 'recent_roulette_wins' and n.name like '%user%'),
  0::bigint, '누가 받았는지는 돌려주지 않는다');

reset role;
set local role anon;
select throws_ok('select * from public.recent_roulette_wins()', '42501', null, '로그인 안 하면 부를 수 없다');

select * from finish();
rollback;
