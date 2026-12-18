-- 운영용 CMS 1단계 (apps/admin). CMS 서버(service_role)만 쓴다. 앱(authenticated)은 아무것도 못 한다.
--
--   admin_members              운영자 역할과 서비스별 접근 범위
--   admin_audit.service        감사 로그에 어느 서비스의 조작인지 남긴다
--   admin_find_users(q)        회원 찾기: 회원 ID, 이메일, 로그인 연결 값(토스 userKey 등)
--   admin_adjust_points(...)   포인트 수동 지급·차감 (원장 source = 'admin')
--
-- 운영자도 Supabase Auth 로 로그인한다. 첫 운영자는 supabase/snippets/admin_members.sql 로 넣는다.

-- ── 운영자 ──────────────────────────────────────────────
-- owner: 전부 + 운영자 관리 / ops: 회원·CS·교환·포인트 / marketing: 공지 / dev: 설정·기능 스위치 / viewer: 보기만
create table public.admin_members (
  user_id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  role text not null check (role in ('owner', 'ops', 'marketing', 'dev', 'viewer')),
  services text[] not null default '{dukbune}' check (cardinality(services) > 0),
  created_at timestamptz not null default now()
);
alter table public.admin_members enable row level security;
-- 정책·권한 없음: service_role 만 읽고 쓴다.

alter table public.admin_audit add column service text;
create index admin_audit_target_idx on public.admin_audit (target_table, target_id);

-- ── 회원 찾기 ───────────────────────────────────────────
-- 회원 ID(uuid)는 정확히, 이메일은 앞부분 일치, 로그인 연결 값(토스 userKey 등)은 정확히 찾는다.
create or replace function public.admin_find_users(p_query text)
returns table (user_id uuid, email text, status text, created_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  with q as (select btrim(coalesce(p_query, '')) as v),
  hits as (
    select u.id
      from public.users u, q
     where q.v ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       and u.id = q.v::uuid
    union
    select al.user_id
      from public.auth_links al
      join auth.users au on al.provider = 'supabase' and au.id::text = al.subject, q
     where char_length(q.v) >= 3 and au.email ilike replace(replace(q.v, '%', ''), '_', '\_') || '%'
    union
    select al.user_id
      from public.auth_links al, q
     where al.provider <> 'supabase' and al.subject = q.v
  )
  select u.id,
         (select au.email
            from public.auth_links al
            join auth.users au on au.id::text = al.subject
           where al.user_id = u.id and al.provider = 'supabase'
           limit 1),
         u.status,
         u.created_at
    from public.users u
    join hits h on h.id = u.id
   order by u.created_at desc
   limit 50
$$;
revoke execute on function public.admin_find_users(text) from public, anon, authenticated;
grant execute on function public.admin_find_users(text) to service_role;

-- ── 포인트 수동 지급·차감 ───────────────────────────────
-- 차감으로 잔액이 음수가 되면 insufficient_balance. 같은 키로 다시 부르면 처음 결과를 돌려준다.
create or replace function public.admin_adjust_points(
  p_user_id uuid,
  p_delta bigint,
  p_reason text,
  p_idempotency_key text
)
returns public.wallet_ledger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_delta is null or p_delta = 0 or abs(p_delta) > 100000 then
    raise exception 'invalid_delta' using errcode = '22023';
  end if;
  if p_reason is null or char_length(btrim(p_reason)) not between 2 and 200 then
    raise exception 'reason_required' using errcode = '22023';
  end if;
  if p_idempotency_key is null or char_length(p_idempotency_key) not between 16 and 100 then
    raise exception 'invalid_idempotency_key' using errcode = '22023';
  end if;
  if not exists (select 1 from public.users where id = p_user_id) then
    raise exception 'user_not_found' using errcode = 'P0001';
  end if;

  return private.post_ledger(
    p_user_id, 'point', p_delta, 'admin', btrim(p_reason), 'admin:' || p_idempotency_key
  );
end;
$$;
revoke execute on function public.admin_adjust_points(uuid, bigint, text, text) from public, anon, authenticated;
grant execute on function public.admin_adjust_points(uuid, bigint, text, text) to service_role;
