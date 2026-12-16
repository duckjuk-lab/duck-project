-- 알림함 (기획서 3-12). 푸시를 못 받은 사람도 보도록 알림을 서버에 남긴다. 90일 동안 보인다.
-- 앱은 자기 알림을 읽기만 한다. 쓰는 건 서버(트리거·service_role)만.
-- 푸시 발송이 붙으면 같은 줄을 푸시로도 보낸다.
create table public.inbox_items (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.users (id) on delete cascade,
  -- 앱 알림함 탭: 펫 · 보상 · 교환 · 공지
  kind text not null check (kind in ('pet', 'reward', 'exchange', 'notice')),
  title text not null check (char_length(title) between 1 and 60),
  body text not null check (char_length(body) between 1 and 300),
  -- 누르면 갈 앱 화면 (예: /support)
  route text check (route ~ '^/[a-z0-9/_-]*$'),
  created_at timestamptz not null default now()
);
create index inbox_items_user_idx on public.inbox_items (user_id, created_at desc);

grant select on public.inbox_items to authenticated;

alter table public.inbox_items enable row level security;

create policy "own inbox, 90 days" on public.inbox_items
  for select to authenticated
  using (user_id = (select private.current_user_id()) and created_at > now() - interval '90 days');

-- 1:1 문의에 답하면 알림함으로 보낸다 (기획서 3-6: 답변은 알림함으로)
create or replace function private.notify_inquiry_answered()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'answered' and old.status is distinct from 'answered' then
    insert into public.inbox_items (user_id, kind, title, body, route)
    values (
      new.user_id,
      case new.kind when 'points' then 'reward' when 'exchange' then 'exchange' else 'notice' end,
      '문의에 답변했어요',
      case when char_length(new.answer) > 300 then left(new.answer, 299) || '…' else new.answer end,
      '/support'
    );
  end if;
  return new;
end;
$$;
revoke execute on function private.notify_inquiry_answered() from public;

create trigger support_inquiries_answered after update on public.support_inquiries
  for each row execute function private.notify_inquiry_answered();
