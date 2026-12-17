-- 키우는 펫 테스트: 먹이를 주면 자라고, 같은 요청은 한 번만, 다 자라면 도감으로
begin;
create extension if not exists pgtap with schema extensions;
select plan(14);

insert into auth.users (id, email, aud, role, instance_id) values
  ('cdcdcdcd-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('cdcdcdcd-2222-2222-2222-222222222222', 'b@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

-- A 에게 먹이 30개
select private.post_ledger(
  (select user_id from public.auth_links where subject = 'cdcdcdcd-1111-1111-1111-111111111111'),
  'care', 30, 'admin', null, 'test:care:a');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"cdcdcdcd-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is((select species from public.choose_pet('cat')), 'cat', '온보딩에서 고양이를 고른다');
select is((select total_fed from public.welcome_feed()), 1, '첫 먹이는 지갑 먹이 없이 1번');
select is((select total_fed from public.welcome_feed()), 1, '첫 먹이는 한 번만');

select is(public.feed_pet(3, 'aaaaaaaa-0000-0000-0000-000000000001'), 27::bigint, '먹이 3개를 뺀다');
select is((select total_fed from public.game_pets), 4, '펫이 3만큼 자란다');
select is(public.feed_pet(3, 'aaaaaaaa-0000-0000-0000-000000000001'), 27::bigint, '같은 요청은 다시 빼지 않는다');
select is((select total_fed from public.game_pets), 4, '같은 요청은 다시 키우지 않는다');
select isnt((select last_fed_at from public.game_pets), null, '먹은 때를 남긴다');

select is((select species from public.choose_pet('duck')), 'cat', '키우기 시작한 펫은 바꾸지 않는다');
select throws_ok($$select public.start_next_pet('dog')$$, 'P0001', 'not_grown', '다 자라기 전에는 도감에 못 올린다');

reset role;
update public.game_pets set total_fed = 2000;
set local role authenticated;
select is((select total_fed from public.start_next_pet('dog', '단짝')), 0, '새 친구는 처음부터');
select results_eq(
  $$select species, affection_title from public.pet_dex$$,
  $$values ('cat'::text, '단짝'::text)$$,
  '다 자란 고양이가 도감에 남는다');

select set_config('request.jwt.claims', '{"sub":"cdcdcdcd-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is((select count(*) from public.pet_dex), 0::bigint, '다른 사람 도감은 안 보인다');
select is((select count(*) from public.game_pets), 0::bigint, '다른 사람 펫은 안 보인다');

select * from finish();
rollback;
