-- 운영자용: 1:1 문의 (SQL Editor 에서 실행). 응답 목표 영업일 2일 안 (기획서 3-6).

-- 1) 답하지 않은 문의, 오래된 순
select id, kind, body, created_at at time zone 'Asia/Seoul' as created_kst, user_id
from public.support_inquiries
where status = 'open'
order by created_at;

-- 2) 답하기 (id 와 답변을 바꿔서 실행). 답하면 사용자 알림함에 "문의에 답변했어요"가 간다 (300자 넘으면 잘림)
-- update public.support_inquiries
--    set status = 'answered', answer = '답변 내용', answered_at = now()
--  where id = 0;
