-- 광고 배치와 광고 보상 (RN 전환 기획서 "광고 배치는 서버에서 정한다").
-- 앱에는 "어느 자리(placement)에 광고가 있다"만 있고, 어느 회사 광고를 몇 번, 얼마의 보상으로
-- 띄울지는 이 표가 정한다. 하루 횟수도 앱이 아니라 서버가 센다.
--
-- 지급 원칙 (20261222000001_server_grants.sql 과 같다):
-- - 먹이(care, 교환 불가)는 앱이 "끝까지 봤다"고 알리면 하루 한도 안에서 바로 준다.
-- - 포인트(point, 교환 가능)는 앱 요청만으로 주지 않는다. 광고사 서버 확인(verify_ad_reward)이 있을 때만 준다.
--   앱인토스 보상형 광고는 서버 확인이 없어서, 포인트를 줄지는 따로 정한다 (docs/rn-migration-plan.md 6장).

-- ── 기능 스위치를 채널별로 ─────────────────────────────────
-- channel = 'all' 은 모든 채널 기본값, 'toss' · 'app' 은 그 채널만 덮어쓴다.
alter table public.feature_flags add column channel text not null default 'all'
  check (channel in ('all', 'toss', 'app'));
alter table public.feature_flags drop constraint feature_flags_pkey;
alter table public.feature_flags add primary key (key, channel);

create or replace function private.flag_enabled(p_key text, p_channel text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select enabled from public.feature_flags where key = p_key and channel = p_channel),
    (select enabled from public.feature_flags where key = p_key and channel = 'all'),
    false
  )
$$;
revoke execute on function private.flag_enabled(text, text) from public;

-- 기존 한 인자 함수는 'all' 줄만 본다 (기존 RPC 동작 그대로)
create or replace function private.flag_enabled(p_key text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select enabled from public.feature_flags where key = p_key and channel = 'all'), false)
$$;
revoke execute on function private.flag_enabled(text) from public;

-- 채널에만 있는 기능 (기본값). CMS 기능 스위치 화면에서 바꾼다.
insert into public.feature_flags (key, channel, enabled) values
  ('offerwall', 'all', false),
  ('offerwall', 'app', true),
  ('steps', 'all', false),
  ('steps', 'app', true),
  ('roulette', 'all', true)
on conflict do nothing;

-- ── 광고 배치 ─────────────────────────────────────────────
create table public.ad_placements (
  service text not null default 'dukbune',
  channel text not null check (channel in ('toss', 'app')),
  placement text not null check (placement ~ '^[a-z][a-z0-9_]{1,40}$'),
  -- 띄울 광고 회사 순서. 앞 회사가 실패하면 다음 회사
  providers text[] not null check (cardinality(providers) >= 1),
  -- 회사별 광고 단위 ID {"toss_ads": "...", "tnk": "..."}
  ad_unit_ids jsonb not null default '{}'::jsonb,
  daily_cap int not null check (daily_cap between 1 and 100),
  reward_food int not null default 0 check (reward_food >= 0),
  -- 광고사 서버 확인이 있을 때만 주는 포인트
  reward_points int not null default 0 check (reward_points >= 0),
  enabled boolean not null default true,
  updated_at timestamptz not null default now(),
  primary key (service, channel, placement)
);
create trigger ad_placements_updated_at before update on public.ad_placements
  for each row execute function private.set_updated_at();

alter table public.ad_placements enable row level security;
grant select on public.ad_placements to authenticated;
create policy "enabled placements" on public.ad_placements
  for select to authenticated using (enabled);

-- 처음 값: 앱인토스 미니앱 1차. 하루 10번, 먹이 10개 (reward_rules 와 같다)
insert into public.ad_placements (channel, placement, providers, daily_cap, reward_food, reward_points) values
  ('toss', 'home_mission', '{toss_ads}', 10, 10, 0),
  ('toss', 'roulette_extra', '{toss_ads}', 1, 0, 0),
  ('app', 'home_mission', '{tnk}', 10, 10, 0),
  ('app', 'roulette_extra', '{tnk}', 1, 0, 0);

-- ── 광고 보상 기록 (노출·완료·지급을 채널별로 센다) ─────────────
create table public.ad_rewards (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users (id) on delete restrict,
  service text not null default 'dukbune',
  channel text not null,
  placement text not null,
  provider text,
  -- 광고사가 준 확인 값. 서버 콜백이 같은 값으로 확인한다
  token text,
  -- 앱이 버튼을 누를 때 만든 요청 id (재시도 안전)
  request_id uuid not null,
  reward_day date not null,
  food int not null default 0,
  points_pending int not null default 0,
  verified_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, request_id)
);
create index ad_rewards_user_day_idx on public.ad_rewards (user_id, channel, placement, reward_day);
create index ad_rewards_stats_idx on public.ad_rewards (service, channel, reward_day);

alter table public.ad_rewards enable row level security;
grant select on public.ad_rewards to authenticated;
create policy "own ad rewards" on public.ad_rewards
  for select to authenticated using (user_id = (select private.current_user_id()));

-- ── 광고를 끝까지 봤다고 알린다 ─────────────────────────────
-- 하루 횟수는 서버가 센다. 같은 p_request 는 한 번만 지급한다. 돌려주는 값:
-- {"food": 받은 먹이, "points_pending": 확인되면 받을 포인트, "used": 오늘 쓴 횟수, "cap": 하루 횟수}
create or replace function public.claim_ad_reward(
  p_channel text,
  p_placement text,
  p_request uuid,
  p_provider text default null,
  p_token text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := private.current_user_id();
  today date := (now() at time zone 'Asia/Seoul')::date;
  v_place public.ad_placements;
  v_used int;
  v_prev public.ad_rewards;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  if p_request is null or p_channel not in ('toss', 'app') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not private.flag_enabled('rewards') then
    raise exception 'rewards_disabled' using errcode = 'P0001';
  end if;

  select * into v_place from public.ad_placements
   where service = 'dukbune' and channel = p_channel and placement = p_placement and enabled;
  if not found then
    raise exception 'unknown_placement' using errcode = '22023';
  end if;

  -- 같은 사람의 광고 보상을 한 줄로 세운다 (동시에 눌러도 한도를 넘지 않게)
  perform pg_advisory_xact_lock(hashtextextended('ad:' || uid, 0));

  -- 재시도: 이미 처리한 요청이면 그때 결과를 돌려준다
  select * into v_prev from public.ad_rewards where user_id = uid and request_id = p_request;
  if found then
    select count(*) into v_used from public.ad_rewards
     where user_id = uid and channel = v_prev.channel and placement = v_prev.placement and reward_day = v_prev.reward_day;
    return jsonb_build_object('food', v_prev.food, 'points_pending', v_prev.points_pending, 'used', v_used, 'cap', v_place.daily_cap);
  end if;

  select count(*) into v_used from public.ad_rewards
   where user_id = uid and channel = p_channel and placement = p_placement and reward_day = today;
  if v_used >= v_place.daily_cap then
    raise exception 'limit_reached' using errcode = 'P0001';
  end if;

  insert into public.ad_rewards (user_id, channel, placement, provider, token, request_id, reward_day, food, points_pending)
  values (uid, p_channel, p_placement, p_provider, p_token, p_request, today, v_place.reward_food, v_place.reward_points);

  if v_place.reward_food > 0 then
    perform private.post_ledger(uid, 'care', v_place.reward_food, 'ad:' || p_placement, today::text,
      'ad:' || uid || ':' || p_request);
  end if;

  return jsonb_build_object('food', v_place.reward_food, 'points_pending', v_place.reward_points, 'used', v_used + 1, 'cap', v_place.daily_cap);
end;
$$;
revoke execute on function public.claim_ad_reward(text, text, uuid, text, text) from public, anon;
grant execute on function public.claim_ad_reward(text, text, uuid, text, text) to authenticated;

-- ── 광고사 서버 확인 → 포인트 지급 (서버·Edge Function 만) ──────────
-- 광고사 콜백이 token 으로 부른다. 한 번만 지급한다. 지급한 포인트를 돌려준다 (이미 확인됐으면 0).
create or replace function public.verify_ad_reward(p_channel text, p_token text)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.ad_rewards;
begin
  select * into v_row from public.ad_rewards
   where channel = p_channel and token = p_token
   for update;
  if not found then
    raise exception 'unknown_token' using errcode = '22023';
  end if;
  if v_row.verified_at is not null then
    return 0;
  end if;

  update public.ad_rewards set verified_at = now() where id = v_row.id;
  if v_row.points_pending > 0 then
    perform private.post_ledger(v_row.user_id, 'point', v_row.points_pending, 'provider', 'ad_reward:' || v_row.id,
      'ad_verify:' || v_row.id);
  end if;
  return v_row.points_pending;
end;
$$;
revoke execute on function public.verify_ad_reward(text, text) from public, anon, authenticated;
grant execute on function public.verify_ad_reward(text, text) to service_role;
