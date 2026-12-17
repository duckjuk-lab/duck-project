-- 오늘의 퀴즈·브랜드 퀴즈를 서버로 옮긴다 (기획서 3-4 퀴즈).
-- 문제와 정답은 서버에만 있고, 채점과 보상(1P + 먹이 5개)도 서버가 한다.
--
--   today_quiz(kind)       오늘 문제. 정답·해설은 주지 않는다.
--   submit_quiz(kind, i)   채점. 하루 2번까지(광고 보고 다시 풀기 1번). 맞히면 1P + 먹이 5개.
--                          정답·해설은 맞혔거나 기회를 다 썼을 때만 알려 준다.
--   reveal_quiz(kind)      틀린 뒤 "정답 볼게요": 남은 기회를 버리고 정답·해설을 받는다.
--
-- 문제는 운영자가 날짜(show_on, KST)별로 넣는다. 그날 문제가 없으면 가장 최근 문제를 낸다.

create table public.quizzes (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('daily', 'brand')),
  show_on date not null,
  category text not null,
  question text not null,
  options text[] not null check (cardinality(options) between 2 and 5),
  answer_index int not null,
  explanation text not null,
  -- 건강 정보는 출처가 있어야 낸다 (기획서 S12)
  source text,
  health boolean not null default false,
  created_at timestamptz not null default now(),
  unique (kind, show_on),
  check (answer_index >= 0 and answer_index < cardinality(options)),
  check (not health or coalesce(btrim(source), '') <> '')
);
-- 정답이 들어 있어서 앱에는 테이블을 열지 않는다 (RPC 로만)
alter table public.quizzes enable row level security;

create table public.quiz_answers (
  user_id uuid not null references public.users (id) on delete cascade,
  kind text not null check (kind in ('daily', 'brand')),
  day date not null,
  quiz_id uuid not null references public.quizzes (id),
  attempts int not null default 0 check (attempts between 0 and 2),
  correct boolean not null default false,
  primary key (user_id, kind, day)
);
alter table public.quiz_answers enable row level security;

-- 오늘(KST) 낼 문제
create or replace function private.quiz_for(p_kind text, p_day date)
returns public.quizzes
language sql
stable
security definer
set search_path = ''
as $$
  select * from public.quizzes
   where kind = p_kind and show_on <= p_day
   order by show_on desc
   limit 1
$$;
revoke execute on function private.quiz_for(text, date) from public;

create or replace function private.quiz_reveal_json(p_quiz public.quizzes)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object('answer_index', p_quiz.answer_index, 'explanation', p_quiz.explanation)
$$;
revoke execute on function private.quiz_reveal_json(public.quizzes) from public;

-- ── 오늘 문제 (정답 없이) ─────────────────────────────────
create or replace function public.today_quiz(p_kind text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  v_quiz public.quizzes;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  v_quiz := private.quiz_for(p_kind, today);
  if v_quiz.id is null then
    return null;
  end if;
  return jsonb_build_object(
    'id', v_quiz.id,
    'category', v_quiz.category,
    'question', v_quiz.question,
    'options', to_jsonb(v_quiz.options),
    'source', v_quiz.source,
    'health', v_quiz.health
  );
end;
$$;
revoke execute on function public.today_quiz(text) from public, anon;
grant execute on function public.today_quiz(text) to authenticated;

-- ── 채점 ─────────────────────────────────────────────────
create or replace function public.submit_quiz(p_kind text, p_choice int)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  v_quiz public.quizzes;
  v_answer public.quiz_answers;
  v_correct boolean;
  v_result jsonb;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_kind is null or p_kind not in ('daily', 'brand') then
    raise exception 'invalid_kind' using errcode = '22023';
  end if;
  v_quiz := private.quiz_for(p_kind, today);
  if v_quiz.id is null then
    raise exception 'no_quiz' using errcode = 'P0001';
  end if;
  if p_choice is null or p_choice < 0 or p_choice >= cardinality(v_quiz.options) then
    raise exception 'invalid_choice' using errcode = '22023';
  end if;

  insert into public.quiz_answers (user_id, kind, day, quiz_id)
  values (uid, p_kind, today, v_quiz.id)
  on conflict do nothing;
  select * into v_answer from public.quiz_answers
   where user_id = uid and kind = p_kind and day = today
   for update;
  if v_answer.correct or v_answer.attempts >= 2 then
    raise exception 'already_answered' using errcode = 'P0001';
  end if;

  v_correct := p_choice = v_quiz.answer_index;
  update public.quiz_answers
     set attempts = attempts + 1, correct = v_correct
   where user_id = uid and kind = p_kind and day = today
  returning * into v_answer;

  if v_correct and private.flag_enabled('rewards') then
    perform private.post_ledger(uid, 'point', 1, 'quiz', today::text,
      'quiz:' || p_kind || ':' || uid || ':' || today);
    -- 먹이는 claim_food('quiz') 와 같은 이름으로 남긴다 (하루 한도를 함께 센다)
    perform private.post_ledger(uid, 'care', 5, 'food:quiz', today::text,
      'food:quiz:' || p_kind || ':' || uid || ':' || today);
  end if;

  v_result := jsonb_build_object('correct', v_correct, 'attempts', v_answer.attempts);
  if v_correct or v_answer.attempts >= 2 then
    v_result := v_result || private.quiz_reveal_json(v_quiz);
  end if;
  return v_result;
end;
$$;
revoke execute on function public.submit_quiz(text, int) from public, anon;
grant execute on function public.submit_quiz(text, int) to authenticated;

-- ── 정답 보기 (남은 기회를 버린다) ─────────────────────────
create or replace function public.reveal_quiz(p_kind text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  v_answer public.quiz_answers;
  v_quiz public.quizzes;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  update public.quiz_answers
     set attempts = 2
   where user_id = uid and kind = p_kind and day = today and attempts >= 1
  returning * into v_answer;
  if not found then
    raise exception 'not_answered' using errcode = 'P0001';
  end if;
  select * into v_quiz from public.quizzes where id = v_answer.quiz_id;
  return private.quiz_reveal_json(v_quiz);
end;
$$;
revoke execute on function public.reveal_quiz(text) from public, anon;
grant execute on function public.reveal_quiz(text) to authenticated;

-- 지금 앱에 있던 문제 (운영자가 날짜별 문제를 넣기 전까지 매일 낸다)
insert into public.quizzes (kind, show_on, category, question, options, answer_index, explanation, source, health) values
  ('daily', '2026-12-01', '경제 상식', E'우리나라 기준금리를\n정하는 곳은?',
   array['기획재정부', '한국은행', '금융위원회'], 1,
   '한국은행 금융통화위원회가 1년에 8번 기준금리를 정해요.', null, false),
  ('brand', '2026-12-01', '브랜드 퀴즈', E'강아지에게 주면\n안 되는 과일은?',
   array['사과', '포도', '블루베리'], 1,
   '포도는 소량만 먹어도 강아지 신장에 해로울 수 있어요.', 'ASPCA 반려동물 독성 정보', true);
