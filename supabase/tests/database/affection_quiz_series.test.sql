-- 애정도·퀴즈 시리즈 기록 테스트: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, email, aud, role, instance_id) values
  ('abababab-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000'),
  ('abababab-2222-2222-2222-222222222222', 'b@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"abababab-1111-1111-1111-111111111111","role":"authenticated"}', true);

-- 애정도
select is((select points from public.play_with_pet()), 1, '놀아 주면 애정도 1');
select public.play_with_pet();
select public.play_with_pet();
select public.play_with_pet();
select is((select plays_today from public.play_with_pet()), 5, '하루 5번까지 논다');
select throws_ok($$select public.play_with_pet()$$, 'P0001', 'no_plays_left', '6번째는 안 된다');
select is((select points from public.pet_affection), 5, '자기 애정도를 읽는다');
select lives_ok($$select public.reset_affection()$$, '새 친구면 처음부터');
select is((select (points, plays_today)::text from public.pet_affection), '(0,5)', '애정도만 0, 오늘 횟수는 그대로');

-- 퀴즈 시리즈
select is(public.answer_series_question('dog-basics', true), array[true], '오늘 문제를 푼다');
select throws_ok($$select public.answer_series_question('dog-basics', false)$$, 'P0001', 'already_answered', '하루 1문제');
select is(public.answer_series_question('cat-basics', true), array[true], '고양이 상식도 하루 1문제, 시리즈마다 따로');
select throws_ok($$select public.answer_series_question('cat-basics', false)$$, 'P0001', 'already_answered', '같은 시리즈는 하루 1문제');
select throws_ok($$select public.answer_series_question('bird-basics', true)$$, '22023', 'invalid_series', '있는 시리즈만');

-- 다른 사람 것은 보이지 않고, 직접 쓸 수 없다
select set_config('request.jwt.claims', '{"sub":"abababab-2222-2222-2222-222222222222","role":"authenticated"}', true);
select is((select count(*) from public.pet_affection), 0::bigint, '다른 사람 애정도는 안 보인다');
select is((select count(*) from public.quiz_series_progress), 0::bigint, '다른 사람 시리즈 진행은 안 보인다');
select throws_ok($$update public.pet_affection set points = 999$$, '42501', null, '애정도를 직접 고칠 수 없다');

reset role;
select is((select count(*) from public.quiz_series_progress where array_length(results, 1) = 1), 2::bigint, '시리즈마다 푼 문제가 남는다');

select * from finish();
rollback;
