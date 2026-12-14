import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';
import '../../rewards/application/wallet.dart';

/// 교환 상품 (시안 예시). 실제로는 reward_products 테이블에서 온다.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.emoji,
    required this.tile,
    this.brand = '',
  });

  final String id;
  final String name;
  final String category;
  final int price;
  final EmojiAsset emoji;
  final Color tile;

  /// 기프티콘 상세에 보이는 사용처
  final String brand;
}

/// 교환 상품은 기프티콘만 (현금성 재화·실물 간식은 다루지 않는다)
const sampleProducts = <Product>[
  Product(
    id: 'iced-americano',
    name: '아이스 아메리카노 T',
    category: '카페 기프티콘',
    price: 4700,
    emoji: EmojiAsset.cupWithStraw,
    tile: AppColors.tileBlue,
    brand: '제휴 카페',
  ),
  Product(
    id: 'hot-latte',
    name: '카페 라떼 T',
    category: '카페 기프티콘',
    price: 5200,
    emoji: EmojiAsset.hotBeverage,
    tile: AppColors.tileLatte,
    brand: '제휴 카페',
  ),
  Product(
    id: 'store-voucher',
    name: '편의점 3천원권',
    category: '편의점 기프티콘',
    price: 3000,
    emoji: EmojiAsset.convenienceStore,
    tile: AppColors.tilePowder,
    brand: '제휴 편의점',
  ),
  Product(
    id: 'store-voucher-5000',
    name: '편의점 5천원권',
    category: '편의점 기프티콘',
    price: 5000,
    emoji: EmojiAsset.convenienceStore,
    tile: AppColors.tileMint,
    brand: '제휴 편의점',
  ),
  Product(
    id: 'gift-card-10000',
    name: '모바일 상품권 1만원',
    category: '상품권 기프티콘',
    price: 10000,
    emoji: EmojiAsset.shoppingBags,
    tile: AppColors.tileLilac,
    brand: '제휴 상품권',
  ),
];

Product productById(String id) => sampleProducts.firstWhere(
  (p) => p.id == id,
  orElse: () => sampleProducts.first,
);

/// 홈: 요즘 제일 많이 바꾸는 기프티콘
final popularGifticons = [
  productById('iced-americano'),
  productById('hot-latte'),
  productById('store-voucher'),
];

/// 혜택: 포인트로 바로 사는 제휴 상품
final partnerProducts = [
  productById('store-voucher-5000'),
  productById('gift-card-10000'),
  productById('hot-latte'),
];

class Coupon {
  const Coupon({
    required this.id,
    required this.product,
    required this.barcode,
    required this.validUntil,
    this.used = false,
  });

  final String id;
  final Product product;
  final String barcode;
  final DateTime validUntil;
  final bool used;

  /// 만료까지 남은 날 (오늘 만료면 0, 지났으면 음수)
  int daysLeft(DateTime now) => DateTime(
    validUntil.year,
    validUntil.month,
    validUntil.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;

  /// 7일 안에 만료되는 안 쓴 기프티콘 (D-n 배지, 맨 위)
  bool expiringSoon(DateTime now) {
    final left = daysLeft(now);
    return !used && left >= 0 && left <= couponExpiringDays;
  }

  /// 사용 표시 없이 유효기간이 지난 기프티콘 ("만료됐어요" 목록)
  bool expired(DateTime now) => !used && daysLeft(now) < 0;

  Coupon markUsed() => Coupon(
    id: id,
    product: product,
    barcode: barcode,
    validUntil: validUntil,
    used: true,
  );
}

/// 이 날 수 안에 만료되면 "곧 만료"로 본다
const couponExpiringDays = 7;

/// 쓸 수 있는 기프티콘은 만료가 가까운 것부터 (기획서 P0-9)
List<Coupon> sortByExpiry(Iterable<Coupon> coupons) =>
    [...coupons]..sort((a, b) => a.validUntil.compareTo(b.validUntil));

class CouponState {
  const CouponState({required this.coupons, required this.verified});

  final List<Coupon> coupons;

  /// 본인인증 여부 (첫 교환 때 한 번)
  final bool verified;
}

class CouponController extends Notifier<CouponState> {
  @override
  CouponState build() => CouponState(
    coupons: [
      Coupon(
        id: 'sample-1',
        product: productById('iced-americano'),
        barcode: '1234 5678 9012',
        validUntil: DateTime(2027, 12, 8),
      ),
      // 시안 예시: 곧 만료되는 기프티콘 (D-n 배지)
      Coupon(
        id: 'sample-expiring',
        product: productById('store-voucher'),
        barcode: '5678 9012 3456',
        validUntil: ref.read(clockProvider)().add(const Duration(days: 3)),
      ),
      // 시안 예시: 사용 표시 없이 만료된 기프티콘 ("만료" 목록)
      Coupon(
        id: 'sample-expired',
        product: productById('hot-latte'),
        barcode: '3456 7890 1234',
        validUntil: ref.read(clockProvider)().subtract(const Duration(days: 5)),
      ),
    ],
    verified: false,
  );

  /// 교환. 포인트가 부족하면 null.
  /// 서버 연동 시 request_redemption RPC → 공급사 발급 결과로 바꾼다.
  Coupon? exchange(Product product) {
    if (!ref
        .read(walletProvider.notifier)
        .spendPoints(
          product.price,
          title: PointTitle.exchange,
          detail: product.name,
        )) {
      return null;
    }
    final n = state.coupons.length + 1;
    final coupon = Coupon(
      id: 'local-$n',
      product: product,
      barcode: '9012 3456 78${n.toString().padLeft(2, '0')}',
      validUntil: DateTime(2027, 12, 8),
    );
    state = CouponState(coupons: [coupon, ...state.coupons], verified: true);
    return coupon;
  }

  void markUsed(String id) {
    state = CouponState(
      coupons: [for (final c in state.coupons) c.id == id ? c.markUsed() : c],
      verified: state.verified,
    );
  }
}

final couponProvider = NotifierProvider<CouponController, CouponState>(
  CouponController.new,
);
