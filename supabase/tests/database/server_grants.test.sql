-- 서버 지급 테스트: 출석 보상, 먹이 받기 한도, 먹이 주기
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

insert into auth.users (id, email, aud, role, instance_id) values
  ('efefefef-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('efefefef-2222-2222-2222-222222222222', 'b@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');
update public.feature_flags set enabled = true where key = 'rewards';

create temp table t_today as select (now() at time zone 'Asia/Seoul')::date as d;
grant select on t_today to authenticated;

create function pg_temp.bal(c text) returns bigint language sql as $$
  select coalesce((select balance from public.wallets where currency = c::public.currency), 0)
$$;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"efefefef-1111-1111-1111-111111111111","role":"authenticated"}', true);

-- 출석
select lives_ok($$select public.check_in()$$, '출석');
select is(pg_temp.bal('point'), 1::bigint, '출석하면 1P');
select is(pg_temp.bal('care'), 5::bigint, '출석하면 먹이 5개');

-- 7일째 출석은 상자 5P 를 더 준다
reset role;
update public.attendance_status set streak = 6, last_day = (select d from t_today) - 1;
delete from public.wallet_ledger where source = 'attendance';
set local role authenticated;
select is((select streak from public.check_in()), 7, '7일째');
select is(pg_temp.bal('point'), 7::bigint, '7일째는 1P + 상자 5P');

-- 먹이 받기
select is(public.claim_food('today_box'), 15::bigint, '오늘 상자 먹이 5개');
select throws_ok($$select public.claim_food('today_box')$$, 'P0001', 'limit_reached', '오늘 상자는 하루 한 번');
select is(public.claim_food('quiz'), 20::bigint, '퀴즈 먹이');
select is(public.claim_food('quiz'), 25::bigint, '퀴즈는 하루 두 번 (오늘의 퀴즈·브랜드 퀴즈)');
select throws_ok($$select public.claim_food('quiz')$$, 'P0001', 'limit_reached', '퀴즈 먹이 한도');
select throws_ok($$select public.claim_food('gold')$$, '22023', 'invalid_kind', '없는 종류');

-- 먹이 주기: 같은 요청은 한 번만 빠진다
select is(public.feed_pet(3, 'aaaaaaaa-0000-0000-0000-000000000001'), 22::bigint, '먹이 3개 주기');
select is(public.feed_pet(3, 'aaaaaaaa-0000-0000-0000-000000000001'), 22::bigint, '재시도해도 한 번만');
select throws_ok($$select public.feed_pet(100, 'aaaaaaaa-0000-0000-0000-000000000002')$$, 'P0001', 'insufficient_balance', '가진 것보다 많이 못 준다');
select throws_ok($$select public.feed_pet(0, 'aaaaaaaa-0000-0000-0000-000000000003')$$, '22023', 'invalid_count', '0개는 안 된다');

reset role;
set local role anon;
select throws_ok($$select public.claim_food('quiz')$$, '42501', null, '로그인 안 하면 못 받는다');

select * from finish();
rollback;
