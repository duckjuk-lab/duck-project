-- 보상·권한 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

-- ── 준비 (postgres 권한) ────────────────────────────────
insert into auth.users (id, email, aud, role, instance_id) values
  ('11111111-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('22222222-2222-2222-2222-222222222222', 'b@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

insert into public.missions (id, title, period, reward_currency, reward_amount, client_claimable)
values ('t_daily', '테스트 출석', 'daily', 'care', 10, true);
insert into public.reward_products (id, name, point_cost, category, stock, provider, enabled)
values ('aaaaaaaa-0000-0000-0000-000000000001', '테스트 상품', 300, 'test', 5, 'mock', true);
update public.feature_flags set enabled = true where key in ('rewards', 'redemption');

select is(
  (select count(*) from public.users u
     join public.auth_links al on al.user_id = u.id
    where al.subject in ('11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222')),
  2::bigint, '가입 시 서비스 회원이 생성된다');

select throws_ok(
  $$insert into public.missions (id, title, period, reward_currency, reward_amount, client_claimable)
    values ('bad', '앱 요청 포인트', 'daily', 'point', 100, true)$$,
  '23514', null, '교환 포인트는 앱 요청 미션으로 만들 수 없다');

-- ── 회원 A ──────────────────────────────────────────────
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is((select count(*) from public.wallets), 2::bigint, '자기 지갑 2개만 보인다');

select throws_ok(
  $$update public.wallets set balance = 999999$$,
  '42501', null, '잔액을 직접 수정할 수 없다');

select throws_ok(
  $$insert into public.wallet_ledger (user_id, currency, delta, balance_after, source, idempotency_key)
    select id, 'point', 1000, 1000, 'hack', 'hack-1' from public.users$$,
  '42501', null, '원장에 직접 쓸 수 없다');

select is(public.claim_mission('t_daily') ->> 'status', 'claimed', '출석 보상 지급');
select is(public.claim_mission('t_daily') ->> 'status', 'already_claimed', '같은 날 두 번째 요청은 지급하지 않는다');
select is((select balance from public.wallets where currency = 'care'), 10::bigint, '육성 재화 10');
select is((select count(*) from public.wallet_ledger), 1::bigint, '원장 1건');

select throws_ok(
  $$select public.request_redemption('aaaaaaaa-0000-0000-0000-000000000001', 'idem-key-0000000001')$$,
  'P0001', 'insufficient_balance', '포인트가 부족하면 교환할 수 없다');

-- 서버(postgres)가 포인트 지급
reset role;
select private.post_ledger(
  (select user_id from public.auth_links where subject = '11111111-1111-1111-1111-111111111111'),
  'point', 500, 'test', null, 'test-grant-a');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is(
  public.request_redemption('aaaaaaaa-0000-0000-0000-000000000001', 'idem-key-0000000002') ->> 'redemption_id',
  public.request_redemption('aaaaaaaa-0000-0000-0000-000000000001', 'idem-key-0000000002') ->> 'redemption_id',
  '같은 교환 요청은 같은 결과를 돌려준다');
select is((select balance from public.wallets where currency = 'point'), 200::bigint, '포인트는 한 번만 차감된다');

-- ── 회원 B ──────────────────────────────────────────────
select set_config('request.jwt.claims', '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}', true);

select is((select count(*) from public.redemptions), 0::bigint, '다른 회원의 교환 내역은 보이지 않는다');
select throws_ok(
  $$select public.settle_redemption((select id from public.redemptions limit 1), 'failed')$$,
  '42501', null, '일반 회원은 교환 결과를 확정할 수 없다');

-- ── 비로그인 ────────────────────────────────────────────
reset role;
set local role anon;
select throws_ok($$select * from public.wallets$$, '42501', null, '비로그인은 지갑을 볼 수 없다');

-- ── 교환 실패 시 환원 (service_role) ────────────────────
reset role;
set local role service_role;
select public.settle_redemption(
  (select id from public.redemptions where idempotency_key = 'idem-key-0000000002'), 'failed');
select public.settle_redemption(
  (select id from public.redemptions where idempotency_key = 'idem-key-0000000002'), 'failed');
reset role;
select is(
  (select w.balance from public.wallets w
     join public.auth_links al on al.user_id = w.user_id
    where al.subject = '11111111-1111-1111-1111-111111111111' and w.currency = 'point'),
  500::bigint, '교환 실패 시 포인트가 한 번만 환원된다');

select * from finish();
rollback;
