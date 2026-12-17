-- 두 번째 퀴즈 시리즈 `고양이 상식`(10문제)을 받는다 (기획서 3-9)

alter table public.quiz_series_progress drop constraint quiz_series_progress_series_id_check;
alter table public.quiz_series_progress
  add constraint quiz_series_progress_series_id_check check (series_id in ('dog-basics', 'cat-basics'));

-- 시리즈마다 문제 수까지 (앱 quizSeriesList 와 같다)
create or replace function public.answer_series_question(p_series text, p_correct boolean)
returns boolean[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  total int := case p_series when 'dog-basics' then 10 when 'cat-basics' then 10 end;
  out_results boolean[];
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if total is null or p_correct is null then
    raise exception 'invalid_series' using errcode = '22023';
  end if;
  insert into public.quiz_series_progress as q (user_id, series_id, results, last_answered_on)
  values (uid, p_series, array[p_correct], today)
  on conflict (user_id, series_id) do update
    set results = q.results || p_correct,
        last_answered_on = today,
        updated_at = now()
    where q.last_answered_on is distinct from today
      and coalesce(array_length(q.results, 1), 0) < total
  returning q.results into out_results;
  if out_results is null then
    raise exception 'already_answered' using errcode = 'P0001';
  end if;
  return out_results;
end;
$$;
