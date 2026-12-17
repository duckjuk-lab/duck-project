-- 서버가 직접 정할 수 있는 보상을 서버에서 지급한다.
-- 출석 포인트·먹이는 출석과 함께, 먹이(교환할 수 없는 재화)는 종류별 하루 한도 안에서 앱 요청으로.
-- 광고를 봐야 받는 포인트(광고 보너스·미션 상자·룰렛·상자 2배)와 퀴즈 포인트는
-- 광고 검증(SSV)·서버 문제 은행이 생긴 뒤 옮긴다 (교환 포인트는 앱 요청만으로 주지 않는다).
-- 금액은 앱 reward_rules.dart 와 같다.

-- ── 출석: 1P + 먹이 5개, 7일째마다 5P ─────────────────────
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

  -- 보상을 꺼 두면 출석만 남긴다
  if private.flag_enabled('rewards') then
    perform private.post_ledger(uid, 'point', 1, 'attendance', today::text,
      'attendance:point:' || uid || ':' || today);
    perform private.post_ledger(uid, 'care', 5, 'attendance', today::text,
      'attendance:care:' || uid || ':' || today);
    if next_streak % 7 = 0 then
      perform private.post_ledger(uid, 'point', 5, 'attendance_box', today::text,
        'attendance_box:' || uid || ':' || today);
    end if;
  end if;

  return query
    select a.streak, a.last_day, a.last_protected_on, a.month_days
      from public.attendance_status a where a.user_id = uid;
end;
$$;

revoke execute on function public.check_in(boolean) from public, anon;
grant execute on function public.check_in(boolean) to authenticated;

-- ── 먹이 받기: 종류별 양·하루 횟수는 서버가 정한다 ─────────────
-- quiz: 오늘의 퀴즈·브랜드 퀴즈 정답, today_box: 오늘 할 일 상자, steps: 걸음 목표,
-- ad: 광고 1회, mission_box: 출석·끼니·퀴즈 상자. 돌려주는 값은 남은 먹이.
create or replace function public.claim_food(p_kind text)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  v_amount int;
  v_limit int;
  v_used int;
  v_row public.wallet_ledger;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if not private.flag_enabled('rewards') then
    raise exception 'rewards_disabled' using errcode = 'P0001';
  end if;

  select k.amount, k.daily_limit into v_amount, v_limit
    from (values
      ('quiz', 5, 2),
      ('today_box', 5, 1),
      ('steps', 3, 1),
      ('ad', 10, 10),
      ('mission_box', 10, 5)
    ) as k (kind, amount, daily_limit)
   where k.kind = p_kind;
  if v_amount is null then
    raise exception 'invalid_kind' using errcode = '22023';
  end if;

  -- 같은 사람의 먹이 받기를 한 줄로 세운다 (동시에 눌러도 한도를 넘지 않게)
  perform pg_advisory_xact_lock(hashtextextended('food:' || uid, 0));

  select count(*) into v_used
    from public.wallet_ledger l
   where l.user_id = uid
     and l.source = 'food:' || p_kind
     and l.source_ref = today::text;
  if v_used >= v_limit then
    raise exception 'limit_reached' using errcode = 'P0001';
  end if;

  v_row := private.post_ledger(uid, 'care', v_amount, 'food:' || p_kind, today::text,
    'food:' || p_kind || ':' || uid || ':' || today || ':' || (v_used + 1));
  return v_row.balance_after;
end;
$$;

revoke execute on function public.claim_food(text) from public, anon;
grant execute on function public.claim_food(text) to authenticated;

-- ── 먹이 주기: 앱이 모아서 보낸다 (원장 줄 수를 줄이려고 한 번에 여러 개) ──
-- p_request 가 같으면 한 번만 빠진다 (재시도 안전). 돌려주는 값은 남은 먹이.
create or replace function public.feed_pet(p_count int, p_request uuid)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  v_row public.wallet_ledger;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_count is null or p_count < 1 or p_count > 200 or p_request is null then
    raise exception 'invalid_count' using errcode = '22023';
  end if;

  v_row := private.post_ledger(uid, 'care', -p_count, 'feed', null,
    'feed:' || uid || ':' || p_request);
  return v_row.balance_after;
end;
$$;

revoke execute on function public.feed_pet(int, uuid) from public, anon;
grant execute on function public.feed_pet(int, uuid) to authenticated;
