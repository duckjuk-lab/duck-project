-- 출석 기록 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);

insert into auth.users (id, email, aud, role, instance_id) values
  ('cdcdcdcd-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('cdcdcdcd-2222-2222-2222-222222222222', 'b@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

create temp table t_today as select (now() at time zone 'Asia/Seoul')::date as d;
grant select on t_today to authenticated;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"cdcdcdcd-1111-1111-1111-111111111111","role":"authenticated"}', true);

select is((select (streak, month_days)::text from public.check_in()), '(1,1)', '처음 출석은 1일째');
select throws_ok($$select public.check_in()$$, 'P0001', 'already_checked_in', '하루 한 번');
select throws_ok($$select public.check_in(true)$$, 'P0001', 'already_checked_in', '지키기도 하루 한 번');

-- 어제까지 5일 연속이었다
reset role;
update public.attendance_status set streak = 5, last_day = (select d from t_today) - 1, month_days = 5;
set local role authenticated;
select is((select streak from public.check_in()), 6, '어제 했으면 이어진다');

-- 그저께까지 5일 연속, 어제 빠졌다
reset role;
update public.attendance_status set streak = 5, last_day = (select d from t_today) - 2;
set local role authenticated;
select is((select streak from public.check_in(true)), 6, '어제 하루 빠진 연속을 지킨다');
select is((select last_protected_on from public.attendance_status), (select d from t_today), '지킨 날이 남는다');

-- 7일 안에 다시 지키려 하면 안 된다
reset role;
update public.attendance_status set streak = 6, last_day = (select d from t_today) - 2;
set local role authenticated;
select throws_ok($$select public.check_in(true)$$, 'P0001', 'cannot_protect', '7일에 한 번만 지킨다');
select is((select streak from public.check_in()), 1, '지키지 않으면 1일째부터');

-- 이틀 넘게 빠지면 지킬 수 없다
reset role;
update public.attendance_status set streak = 9, last_day = (select d from t_today) - 3, last_protected_on = null;
set local role authenticated;
select throws_ok($$select public.check_in(true)$$, 'P0001', 'cannot_protect', '이틀 넘게 빠지면 못 지킨다');

-- 다른 사람 것은 보이지 않고, 직접 쓸 수 없다
select set_config('request.jwt.claims', '{"sub":"cdcdcdcd-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is((select count(*) from public.attendance_status), 0::bigint, '다른 사람 출석은 안 보인다');
select throws_ok($$update public.attendance_status set streak = 99$$, '42501', null, '출석을 직접 고칠 수 없다');

reset role;
set local role anon;
select throws_ok($$select public.check_in()$$, '42501', null, '로그인 안 하면 못 한다');

select * from finish();
rollback;
