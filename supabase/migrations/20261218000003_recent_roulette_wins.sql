-- 룰렛 최근 당첨 소식 (기획서 3-10 "실제 기록만"). 서버 원장에 남은 룰렛 큰 당첨만 보여 준다.
-- 누가 받았는지는 돌려주지 않는다 (언제·얼마만). 원장은 남의 것을 못 읽어서 security definer 로 모은다.
-- 룰렛 지급이 서버로 옮겨 오면(원장 source = 'roulette') 그때부터 채워진다. 그 전에는 빈 목록이다.
create or replace function public.recent_roulette_wins(p_min_points int default 50)
returns table (won_at timestamptz, points bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select created_at, delta
    from public.wallet_ledger
   where source = 'roulette'
     and currency = 'point'
     and delta >= greatest(p_min_points, 10)
     and created_at > now() - interval '7 days'
   order by created_at desc
   limit 5;
$$;
revoke execute on function public.recent_roulette_wins(int) from public, anon;
grant execute on function public.recent_roulette_wins(int) to authenticated;
