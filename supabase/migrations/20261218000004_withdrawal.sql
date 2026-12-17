-- 탈퇴 (기획서 3-11 설정 "탈퇴 전 이유 묻기"). 앱에서 바로 탈퇴한다.
--
-- 개발 제안 (논의 필요):
-- - 로그인 계정(auth.users)과 연결(auth_links)을 바로 지운다. 같은 구글 계정으로 다시 오면 새 회원이다.
-- - 포인트·먹이·기프티콘은 사라진다 (앱에서 탈퇴 전에 알린다).
-- - 포인트 원장(wallet_ledger)과 지갑은 누구 것인지 알 수 없는 채로 남긴다 (정산·분쟁 대비, 지울 수 없게 묶여 있다).
-- - 출생연도·알림함·쇼핑 알림 신청은 지운다. 약관 동의·1:1 문의는 분쟁 대비로 남긴다 (보관 기간은 처리방침에서 정한다).
-- - 탈퇴 이유는 누구 것인지 남기지 않고 통계로만 쌓는다.
alter table public.users add column withdrawn_at timestamptz;

create table public.withdrawal_reasons (
  id bigint generated always as identity primary key,
  -- 고르지 않아도 된다
  reason text check (reason in ('few_points', 'hard_exchange', 'too_many_ads', 'boring_pet', 'other_app', 'etc')),
  created_at timestamptz not null default now()
);
alter table public.withdrawal_reasons enable row level security;
-- 앱은 읽지도 쓰지도 않는다 (withdraw 함수만 쓴다)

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
     set status = 'withdrawn', withdrawn_at = now(), birth_year = null
   where id = uid;
  delete from public.inbox_items where user_id = uid;
  delete from public.feature_waitlist where user_id = uid;
  delete from public.auth_links where user_id = uid;
  delete from auth.users where id = auth_uid;
end;
$$;
revoke execute on function public.withdraw(text) from public, anon;
grant execute on function public.withdraw(text) to authenticated;
