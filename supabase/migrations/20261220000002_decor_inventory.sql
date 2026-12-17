-- 꾸미기 조각·아이템과 오늘 상자 연속 기록을 서버에 남긴다 (기획서 3-2 꾸미기 상점, 3-5 오늘 상자 7일 연속, 3-11 월간 출석).
-- 꾸미기는 돈이 들지 않는 보상이라 오늘 상자를 열었다는 앱의 말을 믿는다. 하루 한 번·값·선물 조건은 서버가 지킨다.
-- 먹이(오늘 상자 먹이 5개)는 먹이 지급이 서버로 옮겨질 때 함께 옮긴다.

-- 아이템 목록 (앱 DecorItem 과 같은 이름·값)
create table public.decor_items (
  id text primary key,
  slot text not null check (slot in ('head', 'outfit', 'room')),
  price int not null check (price > 0),
  sort_order int not null
);
insert into public.decor_items (id, slot, price, sort_order) values
  ('duckCap', 'head', 3, 1),
  ('checkScarf', 'outfit', 3, 2),
  ('stripedTee', 'outfit', 4, 3),
  ('boneToy', 'room', 2, 4),
  ('teddyBear', 'room', 5, 5),
  ('tinyTv', 'room', 6, 6);
grant select on public.decor_items to authenticated;
alter table public.decor_items enable row level security;
create policy "decor items are public" on public.decor_items for select to authenticated using (true);

create table public.decor_inventory (
  user_id uuid primary key references public.users (id) on delete cascade,
  pieces int not null default 0 check (pieces >= 0),
  owned text[] not null default '{}',
  -- 자리마다 하나 (함수가 지킨다)
  equipped text[] not null default '{}',
  -- 오늘 상자를 이어서 연 날 수
  box_streak int not null default 0 check (box_streak >= 0),
  box_opened_on date,
  -- 이번 달 20일 출석 선물을 받은 달 (그 달 1일)
  monthly_gift_month date,
  updated_at timestamptz not null default now()
);
grant select on public.decor_inventory to authenticated;
alter table public.decor_inventory enable row level security;
create policy "own decor" on public.decor_inventory
  for select to authenticated using (user_id = (select private.current_user_id()));

-- 아직 없는 아이템 하나를 준다 (싼 것부터). 다 있으면 조각 3개. 준 아이템 id (없으면 null).
create or replace function private.gift_decor(p_uid uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  item text;
begin
  select i.id into item
    from public.decor_items i, public.decor_inventory d
   where d.user_id = p_uid and not (i.id = any (d.owned))
   order by i.price, i.sort_order
   limit 1;
  if item is null then
    update public.decor_inventory set pieces = pieces + 3, updated_at = now() where user_id = p_uid;
  else
    update public.decor_inventory set owned = owned || item, updated_at = now() where user_id = p_uid;
  end if;
  return item;
end;
$$;
revoke execute on function private.gift_decor(uuid) from public, anon, authenticated;

-- 오늘 상자를 열었다: 조각 1개, 7일 연속이면 아이템 선물. 하루 한 번.
create or replace function public.open_today_box()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  cur public.decor_inventory%rowtype;
  next_streak int;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  insert into public.decor_inventory (user_id) values (uid) on conflict (user_id) do nothing;
  select * into cur from public.decor_inventory where user_id = uid for update;
  if cur.box_opened_on = today then
    raise exception 'already_opened' using errcode = 'P0001';
  end if;
  next_streak := case when cur.box_opened_on = today - 1 then cur.box_streak + 1 else 1 end;
  update public.decor_inventory
     set pieces = pieces + 1, box_streak = next_streak, box_opened_on = today, updated_at = now()
   where user_id = uid;
  if next_streak % 7 = 0 then
    return private.gift_decor(uid);
  end if;
  return null;
end;
$$;

-- 이번 달 20일 출석 선물: 서버 출석 기록이 20일 이상이고 이번 달에 아직 안 받았을 때만
create or replace function public.claim_monthly_decor()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  this_month date := date_trunc('month', today)::date;
  days int;
  gifted date;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  select a.month_days into days from public.attendance_status a
   where a.user_id = uid and date_trunc('month', a.last_day) = this_month;
  if coalesce(days, 0) < 20 then
    raise exception 'not_yet' using errcode = 'P0001';
  end if;
  insert into public.decor_inventory (user_id) values (uid) on conflict (user_id) do nothing;
  select d.monthly_gift_month into gifted from public.decor_inventory d where d.user_id = uid for update;
  if gifted = this_month then
    raise exception 'already_claimed' using errcode = 'P0001';
  end if;
  update public.decor_inventory set monthly_gift_month = this_month where user_id = uid;
  return private.gift_decor(uid);
end;
$$;

-- 조각으로 사고 바로 걸친다
create or replace function public.buy_decor(p_item text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  it public.decor_items%rowtype;
  cur public.decor_inventory%rowtype;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  select * into it from public.decor_items where id = p_item;
  if not found then
    raise exception 'invalid_item' using errcode = '22023';
  end if;
  insert into public.decor_inventory (user_id) values (uid) on conflict (user_id) do nothing;
  select * into cur from public.decor_inventory where user_id = uid for update;
  if p_item = any (cur.owned) then
    raise exception 'already_owned' using errcode = 'P0001';
  end if;
  if cur.pieces < it.price then
    raise exception 'not_enough_pieces' using errcode = 'P0001';
  end if;
  update public.decor_inventory d
     set pieces = d.pieces - it.price,
         owned = d.owned || p_item,
         equipped = array(
           select e from unnest(d.equipped) e
            where e not in (select i.id from public.decor_items i where i.slot = it.slot)
         ) || p_item,
         updated_at = now()
   where d.user_id = uid;
end;
$$;

-- 가진 아이템을 걸치거나(같은 자리 것은 벗는다) 벗는다
create or replace function public.equip_decor(p_item text, p_on boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  it public.decor_items%rowtype;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  select * into it from public.decor_items where id = p_item;
  if not found or p_on is null then
    raise exception 'invalid_item' using errcode = '22023';
  end if;
  update public.decor_inventory d
     set equipped = array(
           select e from unnest(d.equipped) e
            where e not in (select i.id from public.decor_items i where i.slot = it.slot)
         ) || case when p_on then array[p_item] else '{}'::text[] end,
         updated_at = now()
   where d.user_id = uid and p_item = any (d.owned);
  if not found then
    raise exception 'not_owned' using errcode = 'P0001';
  end if;
end;
$$;

revoke execute on function public.open_today_box() from public, anon;
revoke execute on function public.claim_monthly_decor() from public, anon;
revoke execute on function public.buy_decor(text) from public, anon;
revoke execute on function public.equip_decor(text, boolean) from public, anon;
grant execute on function public.open_today_box() to authenticated;
grant execute on function public.claim_monthly_decor() to authenticated;
grant execute on function public.buy_decor(text) to authenticated;
grant execute on function public.equip_decor(text, boolean) to authenticated;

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
  delete from public.decor_inventory where user_id = uid;
  delete from public.feature_waitlist where user_id = uid;
  delete from public.auth_links where user_id = uid;
  delete from auth.users where id = auth_uid;
end;
$$;
