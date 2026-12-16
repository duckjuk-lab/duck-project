-- 공지와 룰렛 확률을 서버 설정으로 (기획서 3-11, 3-12).
-- 운영자가 SQL Editor 에서 올리면 앱 업데이트 없이 바뀐다 (supabase/snippets/notices_and_odds.sql).

-- ── 공지 ────────────────────────────────────────────────
create table public.notices (
  id bigint generated always as identity primary key,
  kind text not null check (kind in ('info', 'event', 'update', 'odds_change')),
  title text not null check (char_length(title) between 1 and 60),
  body text not null check (char_length(body) between 1 and 2000),
  -- 이 시각부터 보인다 (미리 써 두고 예약할 수 있다)
  published_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index notices_published_idx on public.notices (published_at desc);

insert into public.notices (kind, title, body, published_at) values
  ('info', '덕분에를 시작했어요',
   '매일 출석하고 펫을 키우면서 포인트를 모아 보세요. 모은 포인트는 기프티콘으로 바꿀 수 있어요.',
   '2026-12-01 09:00+09'),
  ('info', '광고 보너스 확률표를 공개해요',
   '광고 시청 후 받는 보너스 포인트의 확률을 광고 보너스 화면에서 언제든 볼 수 있어요.',
   '2026-12-08 09:00+09');

-- ── 룰렛 확률 ───────────────────────────────────────────
-- 확률은 고정이고 자동으로 바뀌지 않는다. 바꿀 때는 적용 3일 전 이후 시각으로 새 줄을 넣는다.
-- odds: [{"points": 1, "percent": 63}, ...] 합 100
create table public.roulette_odds_schedule (
  id bigint generated always as identity primary key,
  effective_from timestamptz not null unique,
  odds jsonb not null,
  created_at timestamptz not null default now()
);

create or replace function private.valid_roulette_odds(odds jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(odds) = 'array'
     and jsonb_array_length(odds) > 0
     and coalesce((
       select bool_and(
                jsonb_typeof(o -> 'points') = 'number' and (o ->> 'points')::int > 0
            and jsonb_typeof(o -> 'percent') = 'number' and (o ->> 'percent')::int > 0)
          and sum((o ->> 'percent')::int) = 100
       from jsonb_array_elements(odds) o
     ), false);
$$;
revoke execute on function private.valid_roulette_odds(jsonb) from public;

alter table public.roulette_odds_schedule
  add constraint roulette_odds_valid check (private.valid_roulette_odds(odds));

-- 지금 확률 (시작 값). 아래 트리거보다 먼저 넣는다.
insert into public.roulette_odds_schedule (effective_from, odds) values
  ('2026-12-01 00:00+09',
   '[{"points":1,"percent":63},{"points":2,"percent":25},{"points":3,"percent":8},{"points":5,"percent":3},{"points":50,"percent":1}]');

-- 변경은 3일 뒤부터만, 이미 적용된 확률은 고치거나 지울 수 없다
create or replace function private.guard_roulette_odds()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op in ('UPDATE', 'DELETE') and old.effective_from <= now() then
    raise exception 'odds_already_effective' using errcode = 'P0001';
  end if;
  if tg_op in ('INSERT', 'UPDATE') and new.effective_from < now() + interval '3 days' then
    raise exception 'odds_change_needs_3_days_notice' using errcode = 'P0001';
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;
revoke execute on function private.guard_roulette_odds() from public;

create trigger roulette_odds_guard before insert or update or delete on public.roulette_odds_schedule
  for each row execute function private.guard_roulette_odds();

-- ── 권한: 앱은 읽기만 ────────────────────────────────────
grant select on public.notices, public.roulette_odds_schedule to authenticated;

alter table public.notices enable row level security;
alter table public.roulette_odds_schedule enable row level security;

create policy "published notices" on public.notices
  for select to authenticated using (published_at <= now());
create policy "read roulette odds" on public.roulette_odds_schedule
  for select to authenticated using (true);
