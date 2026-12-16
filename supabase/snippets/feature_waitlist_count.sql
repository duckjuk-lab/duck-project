-- 운영자용: "되면 알려주세요" 신청 수 (SQL Editor 에서 실행)
-- 쇼핑 적립은 500명이 넘으면 개발을 검토한다 (기획서 3-3).
select feature, count(*) as people, min(created_at) as first_at, max(created_at) as last_at
from public.feature_waitlist
group by feature
order by feature;
