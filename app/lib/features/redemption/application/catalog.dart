import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

const sampleProducts = <Product>[
  Product(
    id: 'duck-neck-jerky',
    name: '오리 목뼈 져키 100g',
    category: '강아지 간식',
    price: 6320,
    emoji: EmojiAsset.poultryLeg,
    tile: AppColors.primaryTint,
    brand: '제휴 펫샵',
  ),
  Product(
    id: 'freeze-dried-chicken',
    name: '동결건조 닭가슴살',
    category: '강아지 간식',
    price: 5900,
    emoji: EmojiAsset.cutOfMeat,
    tile: AppColors.tileRose,
    brand: '제휴 펫샵',
  ),
  Product(
    id: 'joint-chewable',
    name: '관절 츄어블 30정',
    category: '강아지 영양제',
    price: 12800,
    emoji: EmojiAsset.pill,
    tile: AppColors.tileBlue,
    brand: '제휴 펫샵',
  ),
  Product(
    id: 'jerky-3',
    name: '강아지 저키 3종',
    category: '강아지 간식',
    price: 8900,
    emoji: EmojiAsset.bone,
    tile: AppColors.primaryTint,
    brand: '제휴 펫샵',
  ),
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
    id: 'nosework-toy',
    name: '노즈워크 장난감',
    category: '강아지 장난감',
    price: 12000,
    emoji: EmojiAsset.teddyBear,
    tile: AppColors.tileSage,
    brand: '제휴 펫샵',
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
];

Product productById(String id) => sampleProducts.firstWhere(
  (p) => p.id == id,
  orElse: () => sampleProducts.first,
);

/// 홈: 강아지 보호자들이 많이 바꾼 간식
final popularSnacks = [
  productById('duck-neck-jerky'),
  productById('freeze-dried-chicken'),
  productById('joint-chewable'),
];

/// 홈: 요즘 제일 많이 바꾸는 기프티콘
final popularGifticons = [
  productById('iced-americano'),
  productById('hot-latte'),
  productById('store-voucher'),
];

/// 혜택: 포인트로 바로 사는 제휴 상품
final partnerProducts = [
  productById('jerky-3'),
  productById('iced-americano'),
  productById('nosework-toy'),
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

  Coupon markUsed() => Coupon(
    id: id,
    product: product,
    barcode: barcode,
    validUntil: validUntil,
    used: true,
  );
}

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
    ],
    verified: false,
  );

  /// 교환. 포인트가 부족하면 null.
  /// 서버 연동 시 request_redemption RPC → 공급사 발급 결과로 바꾼다.
  Coupon? exchange(Product product) {
    if (!ref
        .read(walletProvider.notifier)
        .spendPoints(product.price, title: '${product.name} 교환')) {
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
