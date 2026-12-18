-- 광고 배치·광고 보상: 하루 횟수는 서버가 센다, 재시도는 한 번만, 포인트는 광고사 확인 뒤에만
begin;
create extension if not exists pgtap with schema extensions;
select plan(17);

insert into auth.users (id, email, aud, role, instance_id) values
  ('adadadad-1111-1111-1111-111111111111', 'ad-a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');
update public.feature_flags set enabled = true where key = 'rewards' and channel = 'all';

-- 테스트용 자리: 하루 2번, 먹이 10개, 확인되면 3P
insert into public.ad_placements (channel, placement, providers, daily_cap, reward_food, reward_points)
values ('toss', 'test_slot', '{toss_ads}', 2, 10, 3);
insert into public.ad_placements (channel, placement, providers, daily_cap, reward_food, enabled)
values ('toss', 'off_slot', '{toss_ads}', 2, 10, false);

create function pg_temp.bal(c text) returns bigint language sql as $$
  select coalesce((select balance from public.wallets where currency = c::public.currency), 0)
$$;

-- 채널별 기능 스위치: 채널 줄이 있으면 그 값, 없으면 'all'
select is(private.flag_enabled('offerwall', 'app'), true, '독립 앱은 오퍼월 켬');
select is(private.flag_enabled('offerwall', 'toss'), false, '미니앱은 오퍼월 끔 (all 값)');
select is(private.flag_enabled('rewards', 'toss'), true, '채널 줄이 없으면 all 값');
select is(private.flag_enabled('rewards'), true, '한 인자 함수는 그대로 동작');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"adadadad-1111-1111-1111-111111111111","role":"authenticated"}', true);

select ok((select count(*) from public.ad_placements where placement = 'off_slot') = 0, '꺼진 자리는 앱에 안 보인다');
select ok((select count(*) from public.ad_placements where channel = 'toss' and placement = 'home_mission') = 1, '미니앱 홈 미션 자리');

select is(
  public.claim_ad_reward('toss', 'test_slot', 'aaaaaaaa-0000-0000-0000-000000000001', 'toss_ads', null),
  '{"food": 10, "points_pending": 3, "used": 1, "cap": 2}'::jsonb,
  '끝까지 보면 먹이 10개, 포인트는 확인 대기'
);
select is(pg_temp.bal('care'), 10::bigint, '먹이는 바로 받는다');
select is(pg_temp.bal('point'), 0::bigint, '포인트는 앱 요청만으로 주지 않는다');

select is(
  (public.claim_ad_reward('toss', 'test_slot', 'aaaaaaaa-0000-0000-0000-000000000001', 'toss_ads', null))->>'used',
  '1',
  '같은 요청을 다시 보내도 한 번만'
);
select is(pg_temp.bal('care'), 10::bigint, '재시도해도 먹이는 그대로');

select lives_ok($$select public.claim_ad_reward('toss', 'test_slot', 'aaaaaaaa-0000-0000-0000-000000000002', 'toss_ads', 'tok-2')$$, '두 번째');
select throws_ok(
  $$select public.claim_ad_reward('toss', 'test_slot', 'aaaaaaaa-0000-0000-0000-000000000003', 'toss_ads', null)$$,
  'P0001', 'limit_reached', '하루 횟수를 서버가 막는다'
);
select throws_ok(
  $$select public.claim_ad_reward('toss', 'off_slot', 'aaaaaaaa-0000-0000-0000-000000000004', 'toss_ads', null)$$,
  '22023', 'unknown_placement', '꺼진 자리는 보상 없음'
);
select throws_ok($$select public.verify_ad_reward('toss', 'tok-2')$$, '42501', null, '앱은 포인트 확인을 부를 수 없다');

-- 광고사 서버 콜백 (service_role)
reset role;
set local role service_role;
select is(public.verify_ad_reward('toss', 'tok-2'), 3, '광고사 확인 뒤 포인트 지급');
select is(public.verify_ad_reward('toss', 'tok-2'), 0, '확인은 한 번만');

select * from finish();
rollback;
