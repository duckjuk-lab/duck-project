-- 인증 연결과 접근 제어
-- 원칙: 기본 거부. 자기 데이터 조회만 허용하고, 잔액·원장·지급 상태는 직접 쓰지 못한다.

-- private 스키마 함수는 기본적으로 아무도 실행하지 못한다.
alter default privileges in schema private revoke execute on functions from public;
revoke execute on function private.set_updated_at() from public;

-- ── 현재 로그인 사용자의 서비스 ID ──────────────────────
create or replace function private.current_user_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select al.user_id
  from public.auth_links al
  where al.provider = 'supabase'
    and al.subject = (select auth.uid())::text
$$;

grant usage on schema private to authenticated;
revoke execute on function private.current_user_id() from public;
grant execute on function private.current_user_id() to authenticated;

-- ── 가입 시 서비스 회원·지갑·오리 생성 ───────────────────
create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
begin
  insert into public.users default values returning id into v_user_id;
  insert into public.auth_links (user_id, provider, subject)
    values (v_user_id, 'supabase', new.id::text);
  insert into public.duck_profiles (user_id) values (v_user_id);
  insert into public.wallets (user_id, currency)
    values (v_user_id, 'care'), (v_user_id, 'point');
  return new;
end;
$$;
revoke execute on function private.handle_new_auth_user() from public;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_auth_user();

-- ── 테이블 권한 ─────────────────────────────────────────
-- Data API 역할의 기본 권한을 모두 회수한 뒤 필요한 것만 다시 준다.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke all on all functions in schema public from anon, authenticated;
alter default privileges in schema public revoke all on tables from anon, authenticated;
alter default privileges in schema public revoke all on functions from anon, authenticated, public;

grant select on
  public.users,
  public.auth_links,
  public.pets,
  public.duck_profiles,
  public.wallets,
  public.wallet_ledger,
  public.missions,
  public.mission_claims,
  public.reward_products,
  public.redemptions,
  public.consents,
  public.feature_flags
to authenticated;

grant insert, update, delete on public.pets to authenticated;
grant insert on public.consents to authenticated;
-- provider_events, admin_audit: service_role 전용 (권한 부여 없음)

-- ── RLS ─────────────────────────────────────────────────
alter table public.users enable row level security;
alter table public.auth_links enable row level security;
alter table public.pets enable row level security;
alter table public.duck_profiles enable row level security;
alter table public.wallets enable row level security;
alter table public.wallet_ledger enable row level security;
alter table public.missions enable row level security;
alter table public.mission_claims enable row level security;
alter table public.provider_events enable row level security;
alter table public.reward_products enable row level security;
alter table public.redemptions enable row level security;
alter table public.admin_audit enable row level security;
alter table public.consents enable row level security;
alter table public.feature_flags enable row level security;

create policy "own user" on public.users
  for select to authenticated using (id = (select private.current_user_id()));
create policy "own auth links" on public.auth_links
  for select to authenticated using (user_id = (select private.current_user_id()));

create policy "own pets: select" on public.pets
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own pets: insert" on public.pets
  for insert to authenticated with check (user_id = (select private.current_user_id()));
create policy "own pets: update" on public.pets
  for update to authenticated
  using (user_id = (select private.current_user_id()))
  with check (user_id = (select private.current_user_id()));
create policy "own pets: delete" on public.pets
  for delete to authenticated using (user_id = (select private.current_user_id()));

create policy "own duck" on public.duck_profiles
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own wallets" on public.wallets
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own ledger" on public.wallet_ledger
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own claims" on public.mission_claims
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own redemptions" on public.redemptions
  for select to authenticated using (user_id = (select private.current_user_id()));

create policy "own consents: select" on public.consents
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own consents: insert" on public.consents
  for insert to authenticated with check (user_id = (select private.current_user_id()));

create policy "enabled missions" on public.missions
  for select to authenticated using (enabled);
create policy "enabled products" on public.reward_products
  for select to authenticated using (enabled);
create policy "read flags" on public.feature_flags
  for select to authenticated using (true);
