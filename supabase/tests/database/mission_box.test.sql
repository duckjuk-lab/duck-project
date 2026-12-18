-- 미션 상자 광고 자리: 하루 5개, 먹이 10개만 (포인트 없음), 간식 광고와 따로 센다
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

insert into auth.users (id, email, aud, role, instance_id) values
  ('b0b0b0b0-1111-1111-1111-111111111111', 'box@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');
update public.feature_flags set enabled = true where key = 'rewards' and channel = 'all';

create function pg_temp.bal(c text) returns bigint language sql as $$
  select coalesce((select balance from public.wallets where currency = c::public.currency), 0)
$$;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"b0b0b0b0-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is(
  (select daily_cap || '/' || reward_food || '/' || reward_points from public.ad_placements where channel = 'toss' and placement = 'mission_box'),
  '5/10/0',
  '미니앱 미션 상자: 하루 5개, 먹이 10개, 포인트 0'
);
select ok(exists (select 1 from public.ad_placements where channel = 'app' and placement = 'mission_box'), '독립 앱에도 있다');

select public.claim_ad_reward('toss', 'mission_box', ('b0b0b0b0-0000-0000-0000-00000000000' || n)::uuid, 'toss_ads', null)
  from generate_series(1, 5) as n;
select is(pg_temp.bal('care'), 50::bigint, '상자 5개 = 먹이 50개');
select is(pg_temp.bal('point'), 0::bigint, '포인트는 주지 않는다');
select throws_ok(
  $$select public.claim_ad_reward('toss', 'mission_box', 'b0b0b0b0-0000-0000-0000-000000000009', 'toss_ads', null)$$,
  'P0001', 'limit_reached', '여섯 번째 상자는 서버가 막는다'
);
select is(
  (public.claim_ad_reward('toss', 'home_mission', 'b0b0b0b0-0000-0000-0000-00000000000a', 'toss_ads', null))->>'used',
  '1',
  '간식 광고 횟수와 따로 센다'
);
select is(
  (select count(*)::int from public.ad_rewards where placement = 'mission_box'),
  5,
  '연 상자 수는 ad_rewards 로 센다'
);

select * from finish();
rollback;
