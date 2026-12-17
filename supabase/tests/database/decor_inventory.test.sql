-- 꾸미기·오늘 상자 기록 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(16);

insert into auth.users (id, email, aud, role, instance_id) values
  ('dededede-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('dededede-2222-2222-2222-222222222222', 'b@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

create temp table t_today as select (now() at time zone 'Asia/Seoul')::date as d;
grant select on t_today to authenticated;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"dededede-1111-1111-1111-111111111111","role":"authenticated"}', true);

-- 오늘 상자
select is(public.open_today_box(), null, '오늘 상자를 열면 선물은 아직');
select is((select (pieces, box_streak)::text from public.decor_inventory), '(1,1)', '조각 1개, 1일째');
select throws_ok($$select public.open_today_box()$$, 'P0001', 'already_opened', '하루 한 번');

-- 어제까지 6일 연속 → 오늘 7일째면 아이템 선물 (싼 것부터)
reset role;
update public.decor_inventory set box_streak = 6, box_opened_on = (select d from t_today) - 1;
set local role authenticated;
select is(public.open_today_box(), 'boneToy', '7일 연속이면 아이템 선물');
select is((select owned from public.decor_inventory), array['boneToy'], '선물이 가방에 들어간다');

-- 사기·걸치기
select throws_ok($$select public.buy_decor('duckCap')$$, 'P0001', 'not_enough_pieces', '조각이 모자라면 못 산다');
reset role;
update public.decor_inventory set pieces = 10;
set local role authenticated;
select lives_ok($$select public.buy_decor('checkScarf')$$, '조각으로 산다');
select lives_ok($$select public.buy_decor('stripedTee')$$, '같은 자리 아이템을 또 산다');
select is((select (pieces, equipped)::text from public.decor_inventory), '(3,{stripedTee})', '값만큼 쓰고, 같은 자리는 하나만 걸친다');
select throws_ok($$select public.buy_decor('stripedTee')$$, 'P0001', 'already_owned', '가진 것은 다시 못 산다');
select throws_ok($$select public.buy_decor('crown')$$, '22023', 'invalid_item', '있는 아이템만');
select lives_ok($$select public.equip_decor('boneToy', true)$$, '가진 아이템을 걸친다');
select throws_ok($$select public.equip_decor('tinyTv', true)$$, 'P0001', 'not_owned', '없는 아이템은 못 걸친다');

-- 이번 달 20일 출석 선물
select throws_ok($$select public.claim_monthly_decor()$$, 'P0001', 'not_yet', '20일 전에는 못 받는다');
reset role;
insert into public.attendance_status (user_id, streak, last_day, month_days)
select user_id, 20, (select d from t_today), 20 from public.decor_inventory;
set local role authenticated;
select is(public.claim_monthly_decor(), 'duckCap', '20일 출석이면 아이템 선물');

-- 다른 사람 것은 보이지 않는다
select set_config('request.jwt.claims', '{"sub":"dededede-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is((select count(*) from public.decor_inventory), 0::bigint, '다른 사람 꾸미기는 안 보인다');

select * from finish();
rollback;
