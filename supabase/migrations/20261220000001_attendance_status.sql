-- 출석 기록을 서버에 남긴다 (기획서 3-2 출석체크·스트릭 지키기, 3-11 월간 출석).
-- 연속 일수·이번 달 출석 일수만 센다. 포인트 지급은 광고 검증(SSV)이 정해진 뒤 서버로 옮긴다.
-- 날짜는 한국 날짜로 센다.

create table public.attendance_status (
  user_id uuid primary key references public.users (id) on delete cascade,
  -- 마지막 출석일까지 이어진 날 수
  streak int not null default 0 check (streak >= 0),
  last_day date,
  -- 광고 보고 끊긴 연속을 지킨 마지막 날 (7일에 한 번)
  last_protected_on date,
  -- last_day 가 속한 달에 출석한 날 수
  month_days int not null default 0 check (month_days between 0 and 31),
  updated_at timestamptz not null default now()
);

grant select on public.attendance_status to authenticated;
alter table public.attendance_status enable row level security;
create policy "own attendance" on public.attendance_status
  for select to authenticated using (user_id = (select private.current_user_id()));

-- 오늘 출석. p_protect 면 어제 하루 끊긴 연속(3일 이상)을 이어 준다 (7일에 한 번).
-- 이미 했으면 already_checked_in, 지킬 수 없으면 cannot_protect.
create or replace function public.check_in(p_protect boolean default false)
returns table (streak int, last_day date, last_protected_on date, month_days int)
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  cur public.attendance_status%rowtype;
  next_streak int;
  next_protected date;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;

  insert into public.attendance_status (user_id) values (uid) on conflict (user_id) do nothing;
  select * into cur from public.attendance_status a where a.user_id = uid for update;

  if cur.last_day = today then
    raise exception 'already_checked_in' using errcode = 'P0001';
  end if;

  next_protected := cur.last_protected_on;
  if coalesce(p_protect, false) then
    if cur.last_day = today - 2 and cur.streak >= 3
       and (cur.last_protected_on is null or cur.last_protected_on <= today - 7) then
      next_streak := cur.streak + 1;
      next_protected := today;
    else
      raise exception 'cannot_protect' using errcode = 'P0001';
    end if;
  elsif cur.last_day = today - 1 then
    next_streak := cur.streak + 1;
  else
    next_streak := 1;
  end if;

  update public.attendance_status a
     set streak = next_streak,
         last_day = today,
         last_protected_on = next_protected,
         month_days = case
           when date_trunc('month', cur.last_day) = date_trunc('month', today) then a.month_days + 1
           else 1 end,
         updated_at = now()
   where a.user_id = uid;

  return query
    select a.streak, a.last_day, a.last_protected_on, a.month_days
      from public.attendance_status a where a.user_id = uid;
end;
$$;

revoke execute on function public.check_in(boolean) from public, anon;
grant execute on function public.check_in(boolean) to authenticated;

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
  delete from public.attendance_status where user_id = uid;
  delete from public.feature_waitlist where user_id = uid;
  delete from public.auth_links where user_id = uid;
  delete from auth.users where id = auth_uid;
end;
$$;
