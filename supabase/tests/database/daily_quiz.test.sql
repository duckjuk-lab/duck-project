-- 퀴즈 테스트: 정답은 서버만 알고, 맞히면 1P + 먹이 5개, 하루 2번까지
begin;
create extension if not exists pgtap with schema extensions;
select plan(15);

insert into auth.users (id, email, aud, role, instance_id) values
  ('dededede-1111-1111-1111-111111111111', 'a@test.local', 'authenticated', 'authenticated', '00000000-0000-0000-0000-000000000000');
update public.feature_flags set enabled = true where key = 'rewards';

create function pg_temp.bal(c text) returns bigint language sql as $$
  select coalesce((select balance from public.wallets where currency = c::public.currency), 0)
$$;

set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"dededede-1111-1111-1111-111111111111","role":"authenticated"}', true);

select throws_ok($$select * from public.quizzes$$, '42501', null, '문제 테이블은 앱이 직접 못 읽는다 (정답이 있다)');
select is(public.today_quiz('daily') ->> 'question', E'우리나라 기준금리를\n정하는 곳은?', '오늘 문제');
select ok(not (public.today_quiz('daily') ? 'answer_index'), '오늘 문제에는 정답이 없다');

-- 오늘의 퀴즈: 틀리고 다시 풀어 맞힌다
select is(public.submit_quiz('daily', 0) ->> 'correct', 'false', '틀렸다');
select is(public.submit_quiz('daily', 1) ->> 'correct', 'true', '광고 보고 다시 풀어 맞힌다');
select is(pg_temp.bal('point'), 1::bigint, '맞히면 1P');
select is(pg_temp.bal('care'), 5::bigint, '맞히면 먹이 5개');
select throws_ok($$select public.submit_quiz('daily', 1)$$, 'P0001', 'already_answered', '맞힌 뒤에는 다시 못 푼다');

-- 브랜드 퀴즈: 틀리고 정답을 본다
select ok(not (public.submit_quiz('brand', 0) ? 'answer_index'), '틀리면 아직 정답을 알려 주지 않는다');
select is((public.reveal_quiz('brand') ->> 'answer_index')::int, 1, '정답 볼게요');
select throws_ok($$select public.submit_quiz('brand', 1)$$, 'P0001', 'already_answered', '정답을 본 뒤에는 못 푼다');
select is(pg_temp.bal('point'), 1::bigint, '정답을 보면 포인트는 없다');

select throws_ok($$select public.submit_quiz('daily', 9)$$, '22023', 'invalid_choice', '없는 보기');
select throws_ok($$select public.submit_quiz('gold', 0)$$, '22023', 'invalid_kind', '없는 종류');

reset role;
select throws_ok(
  $$insert into public.quizzes (kind, show_on, category, question, options, answer_index, explanation, health)
    values ('daily', '2030-01-01', '건강', 'q', array['a','b'], 0, 'e', true)$$,
  '23514', null, '건강 문제는 출처가 있어야 한다');

select * from finish();
rollback;
