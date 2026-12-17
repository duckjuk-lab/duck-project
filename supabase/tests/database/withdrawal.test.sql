-- 탈퇴 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);

insert into auth.users (id, email, aud, role, instance_id) values
  ('eeeeeeee-1111-1111-1111-111111111111', 'p@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

select set_config('test.user_p', (select user_id::text from public.auth_links where subject = 'eeeeeeee-1111-1111-1111-111111111111'), true);

insert into public.wallet_ledger (user_id, currency, delta, balance_after, source, idempotency_key)
values (current_setting('test.user_p')::uuid, 'point', 100, 100, 'mission', 'p1');
insert into public.inbox_items (user_id, kind, title, body)
values (current_setting('test.user_p')::uuid, 'notice', '알림', '본문');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"eeeeeeee-1111-1111-1111-111111111111","role":"authenticated"}', true);
select public.set_birth_year(1990);
select public.set_real_pet('dog', '보리');
select public.play_with_pet();
select public.answer_series_question('dog-basics', true);
select public.check_in();
select public.open_today_box();

select throws_ok($$select public.withdraw('bad')$$, '22023', 'invalid_reason', '정한 이유만 받는다');
select lives_ok($$select public.withdraw('too_many_ads')$$, '탈퇴한다');

reset role;
select is((select count(*) from auth.users where id = 'eeeeeeee-1111-1111-1111-111111111111'), 0::bigint, '로그인 계정을 지운다');
select is((select count(*) from public.auth_links where user_id = current_setting('test.user_p')::uuid), 0::bigint, '계정 연결을 지운다');
select is((select (status, birth_year)::text from public.users where id = current_setting('test.user_p')::uuid), '(withdrawn,)', '회원은 탈퇴 상태, 출생연도는 지운다');
select is((select real_pet_name from public.users where id = current_setting('test.user_p')::uuid), null, '반려동물 이름을 지운다');
select is((select count(*) from public.pet_affection where user_id = current_setting('test.user_p')::uuid) + (select count(*) from public.quiz_series_progress where user_id = current_setting('test.user_p')::uuid), 0::bigint, '애정도·퀴즈 시리즈 기록을 지운다');
select is((select count(*) from public.attendance_status where user_id = current_setting('test.user_p')::uuid), 0::bigint, '출석 기록을 지운다');
select is((select count(*) from public.decor_inventory where user_id = current_setting('test.user_p')::uuid), 0::bigint, '꾸미기 기록을 지운다');
select is((select count(*) from public.inbox_items where user_id = current_setting('test.user_p')::uuid), 0::bigint, '알림함을 지운다');
-- 넣어 둔 1줄 + 출석 지급 2줄(1P, 먹이 5개)
select is((select count(*) from public.wallet_ledger where user_id = current_setting('test.user_p')::uuid), 3::bigint, '포인트 원장은 누구 것인지 모르게 남는다');
select is((select reason from public.withdrawal_reasons order by id desc limit 1), 'too_many_ads', '이유는 통계로만 남는다');

select * from finish();
rollback;
