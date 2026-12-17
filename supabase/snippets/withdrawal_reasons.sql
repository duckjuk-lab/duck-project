-- 탈퇴 이유 통계 (최근 30일). SQL Editor 에서 실행.
select coalesce(reason, '(고르지 않음)') as reason, count(*) as n
  from public.withdrawal_reasons
 where created_at > now() - interval '30 days'
 group by 1
 order by n desc;
