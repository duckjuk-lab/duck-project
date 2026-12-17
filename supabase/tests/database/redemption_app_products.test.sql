-- 앱 교환 상품 테스트: app_id 로 찾고, 교환하면 서버 포인트가 빠지고 내 교환만 보인다
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, email, aud, role, instance_id) values
  ('abababab-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('abababab-2222-2222-2222-222222222222', 'b@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');
update public.feature_flags set enabled = true where key = 'redemption';

-- A 에게 5,000P
select private.post_ledger(
  (select user_id from public.auth_links where subject = 'abababab-1111-1111-1111-111111111111'),
  'point', 5000, 'admin', null, 'test:grant:a');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"abababab-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is((select count(*) from public.reward_products where app_id is not null), 5::bigint, '앱 상품 5개가 있다');
select is((select point_cost from public.reward_products where app_id = 'iced-americano'), 4700::bigint, '앱과 같은 가격');

select lives_ok(
  $$select public.request_redemption((select id from public.reward_products where app_id = 'iced-americano'), 'test-key-0000000001')$$,
  '앱 상품으로 교환한다');
select is((select balance from public.wallets where currency = 'point'), 300::bigint, '서버 포인트가 빠진다');
select throws_ok(
  $$select public.request_redemption((select id from public.reward_products where app_id = 'store-voucher-5000'), 'test-key-0000000002')$$,
  'P0001', 'insufficient_balance', '모자라면 못 바꾼다');

select set_config('request.jwt.claims', '{"sub":"abababab-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is((select count(*) from public.redemptions), 0::bigint, '다른 사람 교환은 안 보인다');

select * from finish();
rollback;
