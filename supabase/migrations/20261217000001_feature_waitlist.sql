-- "되면 알려주세요" 신청 (기획서 3-3 쇼핑 적립 수요 확인).
-- 누른 사람 수를 쌓아 운영자가 확인한다. 500명이 넘으면 쇼핑 적립 개발을 검토한다.
-- 한 사람이 같은 기능을 여러 번 눌러도 한 번으로 센다.
create table public.feature_waitlist (
  user_id uuid not null references public.users (id) on delete cascade,
  feature text not null check (feature in ('shopping_cashback')),
  created_at timestamptz not null default now(),
  primary key (user_id, feature)
);
create index feature_waitlist_feature_idx on public.feature_waitlist (feature);

grant select, insert on public.feature_waitlist to authenticated;

alter table public.feature_waitlist enable row level security;

create policy "own waitlist: select" on public.feature_waitlist
  for select to authenticated using (user_id = (select private.current_user_id()));
create policy "own waitlist: insert" on public.feature_waitlist
  for insert to authenticated with check (user_id = (select private.current_user_id()));
