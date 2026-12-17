-- MY 나의 기록 "모은 포인트" (기획서 3-10). 지금까지 적립한 포인트 합계.
-- 교환 취소로 돌려받은 포인트는 모은 게 아니라서 뺀다.
-- 호출한 사람 권한으로 실행해서 RLS("own ledger")가 그대로 걸린다 (자기 원장만 더한다).
create or replace function public.my_earned_points()
returns bigint
language sql
stable
security invoker
set search_path = ''
as $$
  select coalesce(sum(delta), 0)::bigint
    from public.wallet_ledger
   where currency = 'point'
     and delta > 0
     and source <> 'redemption_refund';
$$;
revoke execute on function public.my_earned_points() from public, anon;
grant execute on function public.my_earned_points() to authenticated;
