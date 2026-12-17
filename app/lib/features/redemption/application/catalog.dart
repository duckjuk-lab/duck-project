import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';
import '../../rewards/application/wallet.dart';
import '../../rewards/application/reward_rules.dart';
import '../../rewards/data/wallet_repository.dart';

import 'dart:async';

import '../data/redemption_repository.dart';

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

/// 펫을 다 키우면 받는 선물 (교환 목록에는 없다)
const petGiftProduct = Product(
  id: 'pet-gift',
  name: '편의점 1,500원권',
  category: '펫 선물',
  price: petGiftWon,
  emoji: EmojiAsset.convenienceStore,
  tile: AppColors.primaryTint,
  brand: '제휴 편의점',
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
    this.giftFrom,
  });

  final String id;
  final Product product;
  final String barcode;
  final DateTime validUntil;
  final bool used;

  /// 펫을 다 키워서 받은 선물이면 그 펫 이름 ("콩떡이 준 선물", 기획서 3-7)
  final String? giftFrom;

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
    giftFrom: giftFrom,
  );
}

/// 이 날 수 안에 만료되면 "곧 만료"로 본다
const couponExpiringDays = 7;

/// 쓸 수 있는 기프티콘은 만료가 가까운 것부터 (기획서 P0-9)
List<Coupon> sortByExpiry(Iterable<Coupon> coupons) =>
    [...coupons]..sort((a, b) => a.validUntil.compareTo(b.validUntil));

/// 교환 신청 뒤 기프티콘이 오기 전 상태 (기획서 3-9)
enum DeliveryStatus {
  /// 공급사에 발급을 요청했다. 발송되면 바코드 기프티콘으로 바뀐다
  preparing,

  /// 검토에서 막혔다. 포인트는 돌려주고 고객센터로 안내한다
  needsReview,
}

/// 교환 신청 한 건 (아직 기프티콘이 오지 않은 것)
class Delivery {
  const Delivery({
    required this.id,
    required this.product,
    required this.requestedAt,
    required this.deliverBy,
    this.status = DeliveryStatus.preparing,
  });

  final String id;
  final Product product;
  final DateTime requestedAt;

  /// 이 날까지 보낸다 (3영업일)
  final DateTime deliverBy;
  final DeliveryStatus status;
}

/// 교환하고 기프티콘이 올 때까지 걸리는 영업일
const deliveryBusinessDays = 3;

/// [from] 에서 주말을 빼고 [days] 영업일 뒤 (공휴일은 서버 연동 때)
DateTime addBusinessDays(DateTime from, int days) {
  var d = DateTime(from.year, from.month, from.day);
  var left = days;
  while (left > 0) {
    d = d.add(const Duration(days: 1));
    if (d.weekday != DateTime.saturday && d.weekday != DateTime.sunday) {
      left--;
    }
  }
  return d;
}

class CouponState {
  const CouponState({
    required this.coupons,
    required this.verified,
    this.deliveries = const [],
  });

  final List<Coupon> coupons;

  /// 처음 받은 기프티콘 (목록은 최근 것이 앞이라 맨 끝). 인증샷은 이것에만 연다.
  String? get firstCouponId => coupons.isEmpty ? null : coupons.last.id;

  /// 발송 준비 중·확인이 더 필요한 교환 신청 (기프티콘함 맨 위)
  final List<Delivery> deliveries;

  /// 본인인증 여부 (첫 교환 때 한 번)
  final bool verified;
}

/// 교환 신청이 안 된 까닭
enum ExchangeError {
  /// 교환에 쓸 수 있는 포인트가 모자라다
  notEnough,

  /// 서버에 닿지 못했다 (잠시 뒤 다시)
  failed,
}

typedef ExchangeResult = ({Delivery? delivery, ExchangeError? error});

class CouponController extends Notifier<CouponState> {
  @override
  CouponState build() {
    // 서버 회원은 서버 교환 기록으로 채운다 (시안 예시는 둘러보기·테스트용)
    if (ref.read(walletRepositoryProvider) != null) {
      return _fromServer(ref.watch(remoteRedemptionsProvider).value ?? []);
    }
    return _sample();
  }

  CouponState _fromServer(List<RedemptionRecord> records) {
    final coupons = <Coupon>[];
    final deliveries = <Delivery>[];
    for (final r in records) {
      final product = productById(r.appId);
      switch (r.status) {
        case 'succeeded':
          // 바코드·유효기간은 공급사 연동 때 서버에 남긴다. 지금은 발급 번호와 1년
          coupons.add(
            Coupon(
              id: r.id,
              product: product,
              barcode: r.providerRef ?? '',
              validUntil: r.createdAt.add(const Duration(days: 365)),
            ),
          );
        default:
          deliveries.add(
            Delivery(
              id: r.id,
              product: product,
              requestedAt: r.createdAt,
              deliverBy: addBusinessDays(r.createdAt, deliveryBusinessDays),
              // 실패하면 서버가 포인트를 돌려준다
              status: r.status == 'failed'
                  ? DeliveryStatus.needsReview
                  : DeliveryStatus.preparing,
            ),
          );
      }
    }
    return CouponState(
      coupons: coupons,
      deliveries: deliveries,
      verified: records.isNotEmpty,
    );
  }

  /// 교환 신청. 서버가 있으면 서버(request_redemption)가 포인트를 빼고 기록을 남긴다.
  /// 서버가 없으면 [exchange] 와 같다.
  Future<ExchangeResult> request(
    Product product, {
    bool nextDay = false,
  }) async {
    final repo = ref.read(redemptionRepositoryProvider);
    if (repo == null || ref.read(walletRepositoryProvider) == null) {
      final d = exchange(product, nextDay: nextDay);
      return (delivery: d, error: d == null ? ExchangeError.notEnough : null);
    }
    final wallet = ref.read(walletProvider.notifier);
    if (wallet.exchangeablePoints < product.price) {
      return (delivery: null, error: ExchangeError.notEnough);
    }
    final String id;
    try {
      id = await repo.requestByAppId(
        product.id,
        RedemptionRepository.newIdempotencyKey(),
      );
    } catch (e) {
      debugPrint('[redemption] 교환 신청 실패: $e');
      unawaited(wallet.refresh());
      return (
        delivery: null,
        error: '$e'.contains('insufficient_balance')
            ? ExchangeError.notEnough
            : ExchangeError.failed,
      );
    }
    final now = ref.read(clockProvider)();
    final delivery = Delivery(
      id: id,
      product: product,
      requestedAt: now,
      deliverBy: addBusinessDays(now, deliveryBusinessDays + (nextDay ? 1 : 0)),
    );
    if (ref.mounted) {
      state = CouponState(
        coupons: state.coupons,
        deliveries: [delivery, ...state.deliveries],
        verified: true,
      );
    }
    // 서버 잔액·기록으로 다시 맞춘다
    unawaited(wallet.refresh());
    ref.invalidate(remoteRedemptionsProvider);
    return (delivery: delivery, error: null);
  }

  CouponState _sample() => CouponState(
    coupons: [
      Coupon(
        id: 'sample-1',
        product: productById('iced-americano'),
        barcode: '1234 5678 9012',
        validUntil: DateTime(2027, 12, 8),
      ),
      // 시안 예시: 펫을 다 키워서 받은 선물
      Coupon(
        id: 'sample-pet-gift',
        product: petGiftProduct,
        barcode: '9012 3456 7890',
        validUntil: DateTime(2027, 11, 30),
        giftFrom: '콩떡',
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
    deliveries: [
      // 시안 예시: 검토에서 막힌 교환 ("확인이 더 필요해요")
      Delivery(
        id: 'sample-review',
        product: productById('store-voucher'),
        requestedAt: ref
            .read(clockProvider)()
            .subtract(const Duration(days: 2)),
        deliverBy: ref.read(clockProvider)().add(const Duration(days: 1)),
        status: DeliveryStatus.needsReview,
      ),
    ],
    verified: false,
  );

  /// 교환 신청. 포인트가 부족하면 null.
  /// 포인트는 바로 빠지고, 기프티콘은 [deliveryBusinessDays] 영업일 안에 온다 (발송 준비 중).
  /// [nextDay] 면 오늘 마감이라 처리만 하루 미룬다.
  /// 서버 연동 시 request_redemption RPC → 공급사 발급 결과로 바꾼다.
  Delivery? exchange(Product product, {bool nextDay = false}) {
    if (!ref
        .read(walletProvider.notifier)
        .spendPoints(
          product.price,
          title: PointTitle.exchange,
          detail: product.name,
        )) {
      return null;
    }
    final now = ref.read(clockProvider)();
    final delivery = Delivery(
      id: 'local-${state.coupons.length + state.deliveries.length + 1}',
      product: product,
      requestedAt: now,
      deliverBy: addBusinessDays(now, deliveryBusinessDays + (nextDay ? 1 : 0)),
    );
    state = CouponState(
      coupons: state.coupons,
      deliveries: [delivery, ...state.deliveries],
      verified: true,
    );
    return delivery;
  }

  /// 공급사가 발급하면 발송 준비 중이 바코드 기프티콘이 된다 (서버 푸시로 들어온다)
  Coupon? deliver(String deliveryId, {required String barcode}) {
    final d = state.deliveries.where((x) => x.id == deliveryId).firstOrNull;
    if (d == null) return null;
    final coupon = Coupon(
      id: d.id,
      product: d.product,
      barcode: barcode,
      validUntil: ref.read(clockProvider)().add(const Duration(days: 365)),
    );
    state = CouponState(
      coupons: [coupon, ...state.coupons],
      deliveries: [
        for (final x in state.deliveries)
          if (x.id != deliveryId) x,
      ],
      verified: state.verified,
    );
    return coupon;
  }

  void markUsed(String id) {
    state = CouponState(
      coupons: [for (final c in state.coupons) c.id == id ? c.markUsed() : c],
      deliveries: state.deliveries,
      verified: state.verified,
    );
  }
}

final couponProvider = NotifierProvider<CouponController, CouponState>(
  CouponController.new,
);
