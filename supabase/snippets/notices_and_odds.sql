-- 운영자용: 공지 올리기 · 룰렛 확률 바꾸기 (SQL Editor 에서 실행)

-- 1) 공지 올리기. kind: info(안내) · event(이벤트) · update(업데이트) · odds_change(확률 변경)
-- insert into public.notices (kind, title, body) values ('info', '제목', '내용');

-- 2) 룰렛 확률 바꾸기 (기획서 3-11): 적용 3일 전에 예약하고 같은 날 "확률 변경" 공지를 올린다.
--    3일보다 가까운 날짜는 서버가 막는다. 앱 확률표에 "n월 n일부터 확률이 바뀌어요"가 뜬다.
-- begin;
-- insert into public.roulette_odds_schedule (effective_from, odds) values
--   ('2026-12-20 00:00+09',
--    '[{"points":1,"percent":65},{"points":2,"percent":24},{"points":3,"percent":7},{"points":5,"percent":3},{"points":50,"percent":1}]');
-- insert into public.notices (kind, title, body) values
--   ('odds_change', '룰렛 확률이 바뀌어요', '12월 20일부터 룰렛 확률이 바뀌어요. 바뀌는 확률은 확률표에서 볼 수 있어요.');
-- commit;

-- 3) 지금 확률과 예약된 변경
select effective_from at time zone 'Asia/Seoul' as from_kst, odds,
       effective_from <= now() as applied
from public.roulette_odds_schedule
order by effective_from desc
limit 3;
