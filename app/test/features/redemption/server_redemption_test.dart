import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/core/storage/day_store.dart';
import 'package:duck_app/core/storage/local_store.dart';
import 'package:duck_app/features/redemption/application/catalog.dart';
import 'package:duck_app/features/redemption/data/redemption_repository.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:duck_app/features/rewards/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 서버 지갑 대신: 교환하면 잔액이 빠진다
class _FakeWalletRepo implements WalletRepository {
  _FakeWalletRepo(this.points);

  int points;

  @override
  Future<WalletSnapshot> load(DateTime now) async => WalletSnapshot(
    points: points,
    pointsToday: 0,
    food: 0,
    foodToday: 0,
    history: const [],
  );

  @override
  Future<int> claimFood(FoodKind kind) async => 0;

  @override
  Future<int> feedPet(int count, String requestId) async => 0;
}

/// 서버 교환 대신: request_redemption 처럼 잔액을 빼고 기록을 남긴다
class _FakeRedemptionRepo implements RedemptionRepository {
  _FakeRedemptionRepo(this.wallet, this.now);

  final _FakeWalletRepo wallet;
  final DateTime now;
  final records = <RedemptionRecord>[];
  bool offline = false;

  @override
  Future<String> requestByAppId(String appId, String idempotencyKey) async {
    if (offline) throw Exception('network');
    final price = productById(appId).price;
    if (wallet.points < price) throw Exception('insufficient_balance');
    wallet.points -= price;
    final id = 'r${records.length + 1}';
    records.insert(
      0,
      RedemptionRecord(
        id: id,
        appId: appId,
        status: 'reserved',
        createdAt: now,
      ),
    );
    return id;
  }

  @override
  Future<List<RedemptionRecord>> mine() async => [...records];

  @override
  Future<String> request({
    required String productId,
    required String idempotencyKey,
  }) => throw UnimplementedError();
}

void main() {
  final now = DateTime(2026, 12, 18, 9);

  Future<(ProviderContainer, _FakeWalletRepo, _FakeRedemptionRepo)> make({
    int points = 5000,
  }) async {
    final wallet = _FakeWalletRepo(points);
    final redemption = _FakeRedemptionRepo(wallet, now);
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        walletRepositoryProvider.overrideWithValue(wallet),
        redemptionRepositoryProvider.overrideWithValue(redemption),
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
        dayStoreProvider.overrideWithValue(MemoryDayStore()),
        sessionStoreProvider.overrideWithValue(
          MemorySessionStore(
            const SessionState(loggedIn: true, onboarded: true),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(couponProvider, (_, _) {});
    await c.read(walletProvider.notifier).refresh();
    await c.read(remoteRedemptionsProvider.future);
    return (c, wallet, redemption);
  }

  test('서버 회원의 교환은 서버가 포인트를 빼고 발송 준비 중으로 남는다', () async {
    final (c, wallet, redemption) = await make();
    final result = await c
        .read(couponProvider.notifier)
        .request(productById('iced-americano'));

    expect(result.error, isNull);
    expect(redemption.records, hasLength(1));
    expect(wallet.points, 300);
    await c.read(walletProvider.notifier).refresh();
    expect(c.read(walletProvider).points, 300);

    // 서버 기록을 다시 읽어도 발송 준비 중이 남는다
    await c.read(remoteRedemptionsProvider.future);
    final coupons = c.read(couponProvider);
    expect(coupons.deliveries.single.product.id, 'iced-americano');
    expect(coupons.coupons, isEmpty);
  });

  test('기기에만 있는 포인트로는 교환하지 않는다', () async {
    // 서버 4,950P + 광고 확인 전 적립 100P = 화면 5,050P
    final (c, wallet, redemption) = await make(points: 4950);
    c
        .read(walletProvider.notifier)
        .earn(points: 100, title: PointTitle.adBonus);
    expect(c.read(walletProvider).points, 5050);
    expect(c.read(walletProvider.notifier).exchangeablePoints, 4950);

    final result = await c
        .read(couponProvider.notifier)
        .request(productById('store-voucher-5000'));
    expect(result.error, ExchangeError.notEnough);
    expect(redemption.records, isEmpty);
    expect(wallet.points, 4950);
  });

  test('서버에 닿지 못하면 포인트를 빼지 않고 알린다', () async {
    final (c, _, redemption) = await make();
    redemption.offline = true;
    final result = await c
        .read(couponProvider.notifier)
        .request(productById('store-voucher'));
    expect(result.error, ExchangeError.failed);
    expect(c.read(walletProvider).points, 5000);
    expect(c.read(couponProvider).deliveries, isEmpty);
  });

  test('발급된 교환은 기프티콘, 실패는 확인이 필요한 신청으로 보인다', () async {
    final (c, _, redemption) = await make();
    redemption.records.addAll([
      RedemptionRecord(
        id: 'a',
        appId: 'hot-latte',
        status: 'succeeded',
        createdAt: now,
        providerRef: '1234',
      ),
      RedemptionRecord(
        id: 'b',
        appId: 'store-voucher',
        status: 'failed',
        createdAt: now,
      ),
    ]);
    c.invalidate(remoteRedemptionsProvider);
    await c.read(remoteRedemptionsProvider.future);
    final state = c.read(couponProvider);
    expect(state.coupons.single.barcode, '1234');
    expect(state.deliveries.single.status, DeliveryStatus.needsReview);
  });
}
