-- 앱 교환 상품과 서버 상품을 잇는다 (기획서 3-9 교환).
-- 앱은 상품을 app_id(예: iced-americano)로 부르고, 교환은 request_redemption 으로 서버에서 포인트를 뺀다.
-- 교환소는 feature_flags.redemption 이 켜져 있을 때만 열린다 (운영은 제휴 계약 전까지 꺼 둔다).
-- 가격은 앱 catalog.dart 와 같다. 발급 공급사(기프티쇼 비즈) 상품 코드는 계약 뒤 provider_product_ref 에 넣는다.

alter table public.reward_products add column app_id text unique;

insert into public.reward_products (name, point_cost, category, provider, enabled, app_id) values
  ('아이스 아메리카노 T', 4700, 'gifticon', 'giftishow', true, 'iced-americano'),
  ('카페 라떼 T', 5200, 'gifticon', 'giftishow', true, 'hot-latte'),
  ('편의점 3천원권', 3000, 'gifticon', 'giftishow', true, 'store-voucher'),
  ('편의점 5천원권', 5000, 'gifticon', 'giftishow', true, 'store-voucher-5000'),
  ('모바일 상품권 1만원', 10000, 'gifticon', 'giftishow', true, 'gift-card-10000')
on conflict (app_id) do nothing;
