-- 토스 로그인 (앱인토스). Edge Function(service_role)만 부른다.
-- toss-login: 토스 userKey → Supabase 로그인 사용자 → auth_links(provider='toss') 로 서비스 회원에 잇는다.
-- toss-unlink: 사용자가 토스에서 연결을 끊으면 그 회원의 로그인 세션을 지운다 (포인트·펫은 그대로).

-- ── 토스 userKey 를 서비스 회원에 잇기 ─────────────────────
create or replace function public.link_toss_user(p_auth_uid uuid, p_user_key text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid;
  v_linked uuid;
begin
  if p_user_key is null or p_user_key !~ '^[0-9]+$' then
    raise exception 'invalid_user_key' using errcode = 'P0001';
  end if;

  -- 가입 트리거(handle_new_auth_user)가 만든 서비스 회원
  select user_id into v_user
  from public.auth_links
  where provider = 'supabase' and subject = p_auth_uid::text;
  if v_user is null then
    raise exception 'unknown_auth_user' using errcode = 'P0001';
  end if;

  insert into public.auth_links (user_id, provider, subject)
  values (v_user, 'toss', p_user_key)
  on conflict (provider, subject) do nothing;

  select user_id into v_linked
  from public.auth_links
  where provider = 'toss' and subject = p_user_key;
  -- 같은 userKey 가 다른 회원에 이미 이어져 있으면 막는다 (한 사람 = 한 회원)
  if v_linked is distinct from v_user then
    raise exception 'toss_key_linked_elsewhere' using errcode = 'P0001';
  end if;

  return v_user;
end;
$$;
revoke execute on function public.link_toss_user(uuid, text) from public, anon, authenticated;
grant execute on function public.link_toss_user(uuid, text) to service_role;

-- ── 토스 연결 끊기: 그 회원의 로그인 세션을 지운다 ─────────────
-- 지운 세션 수를 돌려준다. 모르는 userKey 면 0.
create or replace function public.end_toss_sessions(p_user_key text)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  with targets as (
    select s.subject::uuid as auth_uid
    from public.auth_links t
    join public.auth_links s on s.user_id = t.user_id and s.provider = 'supabase'
    where t.provider = 'toss' and t.subject = p_user_key
  ), removed as (
    delete from auth.sessions
    where user_id in (select auth_uid from targets)
    returning 1
  )
  select count(*) into v_count from removed;
  return v_count;
end;
$$;
revoke execute on function public.end_toss_sessions(text) from public, anon, authenticated;
grant execute on function public.end_toss_sessions(text) to service_role;
