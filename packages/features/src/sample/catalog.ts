import type { ColorName, EmojiName } from '@dukbune/ui';

/** 교환 상품·기프티콘 예시. 공급사 계약 전이라 서버에 없다. Flutter: redemption/application/catalog.dart */
export interface Product {
  id: string;
  name: string;
  category: string;
  price: number;
  emoji: EmojiName;
  tile: ColorName;
  /** 기프티콘 상세에 보이는 사용처 */
  brand: string;
}

/** 교환 상품은 기프티콘만 (현금성 재화·실물 간식은 다루지 않는다) */
export const sampleProducts: readonly Product[] = [
  {
    id: 'iced-americano',
    name: '아이스 아메리카노 T',
    category: '카페 기프티콘',
    price: 4700,
    emoji: 'cup-with-straw',
    tile: 'tileBlue',
    brand: '제휴 카페',
  },
  {
    id: 'hot-latte',
    name: '카페 라떼 T',
    category: '카페 기프티콘',
    price: 5200,
    emoji: 'hot-beverage',
    tile: 'tileLatte',
    brand: '제휴 카페',
  },
  {
    id: 'store-voucher',
    name: '편의점 3천원권',
    category: '편의점 기프티콘',
    price: 3000,
    emoji: 'convenience-store',
    tile: 'tilePowder',
    brand: '제휴 편의점',
  },
  {
    id: 'store-voucher-5000',
    name: '편의점 5천원권',
    category: '편의점 기프티콘',
    price: 5000,
    emoji: 'convenience-store',
    tile: 'tileMint',
    brand: '제휴 편의점',
  },
  {
    id: 'gift-card-10000',
    name: '모바일 상품권 1만원',
    category: '상품권 기프티콘',
    price: 10000,
    emoji: 'shopping-bags',
    tile: 'tileLilac',
    brand: '제휴 상품권',
  },
];

export const productById = (id: string | null): Product => sampleProducts.find((p) => p.id === id) ?? sampleProducts[0]!;

/** 홈: 요즘 제일 많이 바꾸는 기프티콘 */
export const popularGifticons = ['iced-americano', 'hot-latte', 'store-voucher'].map(productById);
/** 혜택: 포인트로 바로 사는 제휴 상품 */
export const partnerProducts = ['store-voucher-5000', 'gift-card-10000', 'hot-latte'].map(productById);

export interface Coupon {
  id: string;
  product: Product;
  barcode: string;
  validUntil: Date;
  used: boolean;
}

/** 교환 신청 한 건 (아직 기프티콘이 오지 않은 것) */
export interface Delivery {
  id: string;
  product: Product;
  requestedAt: Date;
  /** 이 날까지 보낸다 (3영업일) */
  deliverBy: Date;
  status: 'preparing' | 'sent' | 'needsReview';
}

const days = (now: Date, n: number) => new Date(now.getTime() + n * 86_400_000);

export const sampleCoupons = (now: Date): Coupon[] => [
  { id: 'sample-1', product: productById('iced-americano'), barcode: '1234 5678 9012', validUntil: new Date(2027, 11, 8), used: false },
  { id: 'sample-expiring', product: productById('store-voucher'), barcode: '5678 9012 3456', validUntil: days(now, 3), used: false },
  { id: 'sample-expired', product: productById('hot-latte'), barcode: '3456 7890 1234', validUntil: days(now, -5), used: false },
];

export const sampleDeliveries = (now: Date): Delivery[] => [{ id: 'sample-review', product: productById('store-voucher'), requestedAt: days(now, -2), deliverBy: days(now, 1), status: 'needsReview' }];
