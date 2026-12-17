-- 보상이 없는 기록을 서버에 남긴다: 애정도(기획서 3-2), 퀴즈 시리즈 진행(3-8).
-- 앱을 지우거나 폰을 바꿔도 이어서 한다. 포인트·먹이를 주지 않아서 앱이 보낸 정답 여부를 그대로 믿는다.
-- 하루 횟수(놀아주기 5번, 시리즈 1문제)는 서버도 한국 날짜로 지킨다.
-- 펫 성장(먹인 양)은 기프티콘으로 이어져서, 먹이 지급이 서버로 옮겨진 뒤에 따로 옮긴다.

create table public.pet_affection (
  user_id uuid primary key references public.users (id) on delete cascade,
  points int not null default 0 check (points >= 0),
  plays_today int not null default 0 check (plays_today between 0 and 5),
  played_on date,
  updated_at timestamptz not null default now()
);

create table public.quiz_series_progress (
  user_id uuid not null references public.users (id) on delete cascade,
  series_id text not null check (series_id in ('dog-basics')),
  results boolean[] not null default '{}',
  last_answered_on date,
  updated_at timestamptz not null default now(),
  primary key (user_id, series_id)
);

grant select on public.pet_affection, public.quiz_series_progress to authenticated;
alter table public.pet_affection enable row level security;
alter table public.quiz_series_progress enable row level security;
create policy "own affection" on public.pet_affection
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own series progress" on public.quiz_series_progress
  for select to authenticated using (user_id = (select private.current_user_id()));

-- 놀아주기 한 번: 애정도 +1, 하루 5번까지
create or replace function public.play_with_pet()
returns table (points int, plays_today int, played_on date)
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  insert into public.pet_affection as a (user_id, points, plays_today, played_on)
  values (uid, 1, 1, today)
  on conflict (user_id) do update
    set points = a.points + 1,
        plays_today = case when a.played_on = today then a.plays_today + 1 else 1 end,
        played_on = today,
        updated_at = now()
    where a.played_on is distinct from today or a.plays_today < 5;
  if not found then
    raise exception 'no_plays_left' using errcode = 'P0001';
  end if;
  return query
    select a.points, a.plays_today, a.played_on from public.pet_affection a where a.user_id = uid;
end;
$$;

-- 새 친구를 데려오면 애정도를 처음부터 (오늘 놀아 준 횟수는 그대로)
create or replace function public.reset_affection()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  update public.pet_affection set points = 0, updated_at = now() where user_id = uid;
end;
$$;

-- 퀴즈 시리즈 오늘 문제 답: 하루 1문제, 시리즈 문제 수까지
create or replace function public.answer_series_question(p_series text, p_correct boolean)
returns boolean[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  total int := case p_series when 'dog-basics' then 10 end;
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

revoke execute on function public.play_with_pet() from public, anon;
revoke execute on function public.reset_affection() from public, anon;
revoke execute on function public.answer_series_question(text, boolean) from public, anon;
grant execute on function public.play_with_pet() to authenticated;
grant execute on function public.reset_affection() to authenticated;
grant execute on function public.answer_series_question(text, boolean) to authenticated;

-- 탈퇴하면 이 기록도 지운다
create or replace function public.withdraw(p_reason text default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  auth_uid uuid := (select auth.uid());
begin
  if uid is null or auth_uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_reason is not null and p_reason not in ('few_points', 'hard_exchange', 'too_many_ads', 'boring_pet', 'other_app', 'etc') then
    raise exception 'invalid_reason' using errcode = '22023';
  end if;

  insert into public.withdrawal_reasons (reason) values (p_reason);

  update public.users
     set status = 'withdrawn', withdrawn_at = now(), birth_year = null,
         real_pet_kind = null, real_pet_name = null
   where id = uid;
  delete from public.inbox_items where user_id = uid;
  delete from public.pet_affection where user_id = uid;
  delete from public.quiz_series_progress where user_id = uid;
  delete from public.feature_waitlist where user_id = uid;
  delete from public.auth_links where user_id = uid;
  delete from auth.users where id = auth_uid;
end;
$$;
