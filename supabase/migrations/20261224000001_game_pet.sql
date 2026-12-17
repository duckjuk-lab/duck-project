-- 키우는 펫(게임 펫)과 도감을 서버에 남긴다 (기획서 3-5 펫 성장, 3-7 도감).
-- 휴대폰을 바꾸거나 앱을 지워도 펫이 이어진다.
-- 사용자 반려동물 정보(public.pets)와는 다른 것이다: 이쪽은 앱 안에서 먹이로 키우는 콩떡·인절미·두부.
--
-- 쓰기는 모두 RPC 로만 한다:
--   feed_pet       먹이를 빼면서 같은 트랜잭션에서 total_fed 를 올린다 (같은 요청은 한 번만)
--   welcome_feed   온보딩 첫 먹이 (지갑 먹이 없이 1번, 한 번도 안 먹은 펫만)
--   choose_pet     온보딩에서 고른 동물 (아직 키우기 전일 때만 바꿀 수 있다)
--   start_next_pet 다 자란 펫을 도감에 올리고 새 친구를 처음부터 키운다
-- 다 자라는 먹이 수(2,000)는 앱 reward_rules.dart petGrowFood 와 같다.

create table public.game_pets (
  user_id uuid primary key references public.users (id) on delete cascade,
  species text not null default 'dog' check (species in ('dog', 'cat', 'duck')),
  total_fed int not null default 0 check (total_fed >= 0),
  last_fed_at timestamptz,
  adopted_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.pet_dex (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  species text not null check (species in ('dog', 'cat', 'duck')),
  adopted_at timestamptz not null,
  graduated_at timestamptz not null default now(),
  -- 졸업할 때 애정 단계 이름 (앱이 정한다, 보여 주기만 한다)
  affection_title text not null default '' check (char_length(affection_title) <= 30)
);
create index pet_dex_user_idx on public.pet_dex (user_id, graduated_at desc);

create trigger game_pets_updated_at before update on public.game_pets
  for each row execute function private.set_updated_at();

grant select on public.game_pets, public.pet_dex to authenticated;
alter table public.game_pets enable row level security;
alter table public.pet_dex enable row level security;
create policy "own game pet" on public.game_pets
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own pet dex" on public.pet_dex
  for select to authenticated using (user_id = (select private.current_user_id()));

-- 없으면 강아지로 만든다
create or replace function private.ensure_game_pet(p_user_id uuid)
returns public.game_pets
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_pet public.game_pets;
begin
  insert into public.game_pets (user_id) values (p_user_id) on conflict do nothing;
  select * into v_pet from public.game_pets where user_id = p_user_id for update;
  return v_pet;
end;
$$;
revoke execute on function private.ensure_game_pet(uuid) from public;

-- ── 먹이 주기: 먹이를 빼고 펫을 키운다 ────────────────────
create or replace function public.feed_pet(p_count int, p_request uuid)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  v_key text;
  v_row public.wallet_ledger;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_count is null or p_count < 1 or p_count > 200 or p_request is null then
    raise exception 'invalid_count' using errcode = '22023';
  end if;

  v_key := 'feed:' || uid || ':' || p_request;
  -- 같은 사람의 먹이 주기는 하나씩 (같은 요청을 두 번 키우지 않게)
  perform pg_advisory_xact_lock(hashtext(v_key));
  select * into v_row from public.wallet_ledger where idempotency_key = v_key;
  if found then
    return v_row.balance_after;
  end if;

  v_row := private.post_ledger(uid, 'care', -p_count, 'feed', null, v_key);
  perform private.ensure_game_pet(uid);
  update public.game_pets
     set total_fed = total_fed + p_count, last_fed_at = now()
   where user_id = uid;
  return v_row.balance_after;
end;
$$;
revoke execute on function public.feed_pet(int, uuid) from public, anon;
grant execute on function public.feed_pet(int, uuid) to authenticated;

-- ── 온보딩 첫 먹이 (지갑 먹이 없이) ───────────────────────
create or replace function public.welcome_feed()
returns public.game_pets
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  v_pet public.game_pets;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  v_pet := private.ensure_game_pet(uid);
  if v_pet.total_fed = 0 then
    update public.game_pets set total_fed = 1, last_fed_at = now()
     where user_id = uid returning * into v_pet;
  end if;
  return v_pet;
end;
$$;
revoke execute on function public.welcome_feed() from public, anon;
grant execute on function public.welcome_feed() to authenticated;

-- ── 온보딩에서 고른 동물 ─────────────────────────────────
create or replace function public.choose_pet(p_species text)
returns public.game_pets
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  v_pet public.game_pets;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_species is null or p_species not in ('dog', 'cat', 'duck') then
    raise exception 'invalid_species' using errcode = '22023';
  end if;
  v_pet := private.ensure_game_pet(uid);
  -- 키우기 시작한 펫(첫 먹이 뒤)은 바꾸지 않는다
  if v_pet.total_fed <= 1 then
    update public.game_pets set species = p_species, adopted_at = now()
     where user_id = uid returning * into v_pet;
  end if;
  return v_pet;
end;
$$;
revoke execute on function public.choose_pet(text) from public, anon;
grant execute on function public.choose_pet(text) to authenticated;

-- ── 다 자란 펫을 도감에 올리고 새 친구를 키운다 ───────────
create or replace function public.start_next_pet(p_species text, p_affection_title text default '')
returns public.game_pets
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  v_pet public.game_pets;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_species is null or p_species not in ('dog', 'cat', 'duck') then
    raise exception 'invalid_species' using errcode = '22023';
  end if;
  v_pet := private.ensure_game_pet(uid);
  if v_pet.total_fed < 2000 then
    raise exception 'not_grown' using errcode = 'P0001';
  end if;

  insert into public.pet_dex (user_id, species, adopted_at, affection_title)
  values (uid, v_pet.species, v_pet.adopted_at, left(coalesce(p_affection_title, ''), 30));

  update public.game_pets
     set species = p_species, total_fed = 0, last_fed_at = null, adopted_at = now()
   where user_id = uid
  returning * into v_pet;
  return v_pet;
end;
$$;
revoke execute on function public.start_next_pet(text, text) from public, anon;
grant execute on function public.start_next_pet(text, text) to authenticated;
