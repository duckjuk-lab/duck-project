-- 미션 상자 광고 자리 (기획서 3-5 미션 상자, 2026-12-16 변경)
-- 미션(출석·밥 시간·퀴즈)을 하면 상자가 생기고, 보상형 광고 1번을 보면 열린다. 하루 최대 5개.
-- 간식 광고(home_mission, 하루 10번)와 따로 센다 (2026-12-17 결정). 상자에는 5분 대기를 두지 않는다.
-- 보상은 먹이 10개만: 미니앱 광고 정책 ①(포인트는 광고사 서버 확인이 있을 때만). 독립 앱에서 광고사 확인이 붙으면
-- 기획서의 1~10P 를 verify_ad_reward 쪽으로 더한다.
-- 상자를 몇 개 열었는지는 ad_rewards(placement = 'mission_box') 오늘 줄 수로 센다.
insert into public.ad_placements (channel, placement, providers, daily_cap, reward_food, reward_points) values
  ('toss', 'mission_box', '{toss_ads}', 5, 10, 0),
  ('app', 'mission_box', '{tnk}', 5, 10, 0)
on conflict (service, channel, placement) do nothing;
