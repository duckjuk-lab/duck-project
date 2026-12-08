-- 초기 스키마: 회원, 반려동물, 오리, 지갑·원장, 미션, 교환, 운영 기록
-- 규칙: 금액은 BIGINT 정수, 시간은 timestamptz, 원장은 추가만 한다.

create schema if not exists private;
revoke all on schema private from public;

-- 두 재화는 완전히 분리한다.
--   care : 육성 재화. 오리 사료·EXP·꾸미기 전용. 양도·현금성 전환 불가.
--   point: 교환 포인트. 현금성 가치. 서버만 지급·차감.
create type public.currency as enum ('care', 'point');

create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- ── 회원 ────────────────────────────────────────────────
-- users.id 는 서비스 자체 ID. 인증 수단(provider)이 바뀌어도 유지된다.
create table public.users (
  id uuid primary key default gen_random_uuid(),
  status text not null default 'active'
    check (status in ('active', 'suspended', 'withdrawn')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.auth_links (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users (id) on delete cascade,
  provider text not null,
  subject text not null,
  created_at timestamptz not null default now(),
  unique (provider, subject)
);
create index auth_links_user_id_idx on public.auth_links (user_id);

-- ── 반려동물 ────────────────────────────────────────────
create table public.pets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 30),
  species text not null check (species in ('dog', 'cat', 'other')),
  breed text,
  birth_date date,
  image_key text, -- 비공개 Storage 객체 키. 공개 URL 을 저장하지 않는다.
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index pets_user_id_idx on public.pets (user_id);

-- ── 오리 ────────────────────────────────────────────────
create table public.duck_profiles (
  user_id uuid primary key references public.users (id) on delete cascade,
  level int not null default 1 check (level >= 1),
  exp bigint not null default 0 check (exp >= 0),
  food bigint not null default 0 check (food >= 0),
  equipped_items jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- ── 지갑·원장 ───────────────────────────────────────────
-- 거래 기록은 법정 보존 대상이므로 회원 삭제 시 함께 지우지 않는다(restrict).
create table public.wallets (
  user_id uuid not null references public.users (id) on delete restrict,
  currency public.currency not null,
  balance bigint not null default 0 check (balance >= 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, currency)
);

create table public.wallet_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users (id) on delete restrict,
  currency public.currency not null,
  delta bigint not null check (delta <> 0),
  balance_after bigint not null check (balance_after >= 0),
  source text not null,       -- mission, redemption, redemption_refund, provider, admin ...
  source_ref text,
  idempotency_key text not null unique,
  created_at timestamptz not null default now()
);
create index wallet_ledger_user_created_idx
  on public.wallet_ledger (user_id, created_at desc);

-- ── 미션 ────────────────────────────────────────────────
create table public.missions (
  id text primary key,
  title text not null,
  period text not null check (period in ('daily', 'once')),
  reward_currency public.currency not null,
  reward_amount bigint not null check (reward_amount > 0),
  -- 앱이 직접 claim_mission 으로 요청할 수 있는 미션. 교환 포인트는 앱 요청으로 지급하지 않는다.
  client_claimable boolean not null default false,
  enabled boolean not null default true,
  created_at timestamptz not null default now(),
  check (not client_claimable or reward_currency = 'care')
);

create table public.mission_claims (
  id bigint generated always as identity primary key,
  mission_id text not null references public.missions (id),
  user_id uuid not null references public.users (id) on delete restrict,
  period_key text not null, -- daily: KST 날짜(YYYY-MM-DD), once: 'once'
  status text not null default 'completed' check (status in ('completed')),
  reward_snapshot jsonb not null,
  ledger_id bigint references public.wallet_ledger (id),
  created_at timestamptz not null default now(),
  unique (user_id, mission_id, period_key)
);

-- ── 외부 공급사 콜백 ────────────────────────────────────
create table public.provider_events (
  id bigint generated always as identity primary key,
  provider text not null,
  event_id text not null,
  payload_hash text not null,
  status text not null default 'received'
    check (status in ('received', 'processed', 'rejected')),
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  unique (provider, event_id)
);

-- ── 교환소 ──────────────────────────────────────────────
create table public.reward_products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  point_cost bigint not null check (point_cost > 0),
  category text not null,
  stock int check (stock >= 0), -- null = 재고 무제한(제휴사 관리)
  provider text,
  provider_product_ref text,
  enabled boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.redemptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete restrict,
  product_id uuid not null references public.reward_products (id),
  cost bigint not null check (cost > 0),
  -- reserved: 포인트 차감 완료 / requested: 공급사 호출 / unknown: 결과 불명(정산 후 처리)
  status text not null default 'reserved'
    check (status in ('reserved', 'requested', 'succeeded', 'failed', 'unknown')),
  provider_ref text,
  idempotency_key text not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index redemptions_user_created_idx
  on public.redemptions (user_id, created_at desc);
create index redemptions_status_idx on public.redemptions (status);

-- ── 운영 ────────────────────────────────────────────────
create table public.admin_audit (
  id bigint generated always as identity primary key,
  admin_id uuid not null,
  action text not null,
  target_table text,
  target_id text,
  before jsonb,
  after jsonb,
  reason text,
  created_at timestamptz not null default now()
);
create index admin_audit_created_idx on public.admin_audit (created_at desc);

create table public.consents (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users (id) on delete cascade,
  consent_type text not null, -- terms, privacy, reward_terms, marketing ...
  version text not null,
  agreed boolean not null,
  created_at timestamptz not null default now()
);
create index consents_user_id_idx on public.consents (user_id);

-- 서비스 중단용 스위치. 이상 지급 탐지 시 false 로 바꾼다.
create table public.feature_flags (
  key text primary key,
  enabled boolean not null,
  updated_at timestamptz not null default now()
);
insert into public.feature_flags (key, enabled) values
  ('rewards', true),     -- 미션 보상 지급
  ('redemption', false); -- 교환소 (제휴 계약 전까지 off)

-- updated_at 자동 갱신
create trigger users_updated_at before update on public.users
  for each row execute function private.set_updated_at();
create trigger pets_updated_at before update on public.pets
  for each row execute function private.set_updated_at();
create trigger duck_profiles_updated_at before update on public.duck_profiles
  for each row execute function private.set_updated_at();
create trigger wallets_updated_at before update on public.wallets
  for each row execute function private.set_updated_at();
create trigger reward_products_updated_at before update on public.reward_products
  for each row execute function private.set_updated_at();
create trigger redemptions_updated_at before update on public.redemptions
  for each row execute function private.set_updated_at();
create trigger feature_flags_updated_at before update on public.feature_flags
  for each row execute function private.set_updated_at();
