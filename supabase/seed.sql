-- 로컬 테스트 전용 더미 데이터. 운영 DB 에는 적용하지 않는다.
-- 실제 보상 없이 가상 상품만 사용한다.

insert into public.missions (id, title, period, reward_currency, reward_amount, client_claimable)
values
  ('daily_checkin', '출석 체크', 'daily', 'care', 10, true),
  ('first_pet_profile', '반려동물 등록', 'once', 'care', 50, false)
on conflict (id) do nothing;

insert into public.reward_products (name, point_cost, category, stock, provider, enabled)
values
  ('[테스트] 커피 기프티콘', 4500, 'gifticon', 100, 'mock', true),
  ('[테스트] 반려용품 할인쿠폰', 1000, 'pet_benefit', null, 'mock', true);

update public.feature_flags set enabled = true where key = 'redemption';
