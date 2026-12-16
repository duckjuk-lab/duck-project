-- 1:1 문의 (기획서 3-6 고객센터). 앱에서 남기고, 운영자(친구, CS 담당)가 SQL Editor 에서 답한다.
-- 응답 목표는 영업일 2일 안. 답변 알림은 푸시 연동 뒤 알림함으로 보낸다.
-- 스크린샷 첨부는 Storage 비용 때문에 아직 받지 않는다.
create table public.support_inquiries (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users (id) on delete cascade,
  kind text not null check (kind in ('points', 'exchange', 'station', 'account', 'etc')),
  body text not null check (char_length(btrim(body)) between 5 and 1000),
  status text not null default 'open' check (status in ('open', 'answered')),
  answer text,
  answered_at timestamptz,
  created_at timestamptz not null default now(),
  check ((status = 'answered') = (answer is not null and answered_at is not null))
);
create index support_inquiries_user_idx on public.support_inquiries (user_id, created_at desc);
create index support_inquiries_open_idx on public.support_inquiries (created_at) where status = 'open';

-- 도배 막기: 한 사람이 하루(한국 시간)에 남길 수 있는 문의 수
create or replace function private.limit_support_inquiries()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  today_count int;
begin
  select count(*) into today_count
  from public.support_inquiries
  where user_id = new.user_id
    and (created_at at time zone 'Asia/Seoul')::date = (now() at time zone 'Asia/Seoul')::date;
  if today_count >= 10 then
    raise exception 'too_many_inquiries' using errcode = 'P0001';
  end if;
  return new;
end;
$$;
revoke execute on function private.limit_support_inquiries() from public;

create trigger support_inquiries_limit before insert on public.support_inquiries
  for each row execute function private.limit_support_inquiries();

-- 앱은 자기 문의를 남기고 읽기만 한다. 답변은 service_role(운영자)만 쓴다.
grant select on public.support_inquiries to authenticated;
grant insert (user_id, kind, body) on public.support_inquiries to authenticated;

alter table public.support_inquiries enable row level security;

create policy "own inquiries: select" on public.support_inquiries
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own inquiries: insert" on public.support_inquiries
  for insert to authenticated with check (user_id = (select private.current_user_id()));
