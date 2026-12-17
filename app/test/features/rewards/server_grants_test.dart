import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/core/storage/day_store.dart';
import 'package:duck_app/core/storage/local_store.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/redemption/application/catalog.dart';
import 'package:duck_app/features/rewards/application/ads.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:duck_app/features/rewards/data/wallet_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 서버 대신: 잔액을 들고 있고 받은 요청을 적어 둔다
class _FakeWalletRepo implements WalletRepository {
  int points = 100;
  int food = 20;
  final claims = <FoodKind>[];
  final feeds = <int>[];

  @override
  Future<WalletSnapshot> load(DateTime now) async => WalletSnapshot(
    points: points,
    pointsToday: 0,
    food: food,
    foodToday: 0,
    history: const [],
  );

  @override
  Future<int> claimFood(FoodKind kind) async {
    claims.add(kind);
    food += 5;
    return food;
  }

  @override
  Future<int> feedPet(int count, String requestId) async {
    feeds.add(count);
    food -= count;
    return food;
  }
}

void main() {
  final now = DateTime(2026, 12, 18, 9);

  ProviderContainer make(_FakeWalletRepo repo, LocalStore local, DayStore day) {
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        walletRepositoryProvider.overrideWithValue(repo),
        localStoreProvider.overrideWithValue(local),
        dayStoreProvider.overrideWithValue(day),
        sessionStoreProvider.overrideWithValue(
          MemorySessionStore(
            const SessionState(loggedIn: true, onboarded: true),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('서버에 아직 없는 포인트는 기기에 남아 다시 켜도 서버 잔액에 더해진다', () async {
    final repo = _FakeWalletRepo();
    final local = MemoryLocalStore();
    final day = MemoryDayStore();
    final first = make(repo, local, day);
    first.read(walletProvider);
    await first.read(walletProvider.notifier).refresh();
    first
        .read(walletProvider.notifier)
        .earn(points: 3, title: PointTitle.adBonus);
    expect(first.read(walletProvider).points, 103);

    // 앱을 다시 켠다
    final again = make(repo, local, day);
    again.read(walletProvider);
    await again.read(walletProvider.notifier).refresh();
    final w = again.read(walletProvider);
    expect(w.points, 103);
    expect(w.pointsToday, 3);
    expect(w.history.first.title, PointTitle.adBonus);
  });

  test('출석처럼 서버가 함께 준 보상은 기기에 따로 남기지 않는다', () async {
    final repo = _FakeWalletRepo();
    final local = MemoryLocalStore();
    final c = make(repo, local, MemoryDayStore());
    c.read(walletProvider);
    c
        .read(walletProvider.notifier)
        .earn(points: 1, food: 5, title: PointTitle.attendance, onServer: true);
    expect(local.read(pendingPointsKey), isNull);
    expect(repo.claims, isEmpty);
  });

  test('먹이는 종류를 붙여 서버에서 받는다', () async {
    final repo = _FakeWalletRepo();
    final c = make(repo, MemoryLocalStore(), MemoryDayStore());
    c.read(walletProvider);
    c.read(walletProvider.notifier).earn(food: 5, foodKind: FoodKind.todayBox);
    await pumpEventQueue();
    expect(repo.claims, [FoodKind.todayBox]);
    expect(c.read(walletProvider).food, 25);
  });

  test('연달아 준 먹이는 모아서 한 번에 서버에서 뺀다', () {
    fakeAsync((async) {
      final repo = _FakeWalletRepo();
      final c = make(repo, MemoryLocalStore(), MemoryDayStore());
      c.read(walletProvider);
      c.read(walletProvider.notifier).refresh();
      async.flushMicrotasks();
      for (var i = 0; i < 3; i++) {
        expect(c.read(walletProvider.notifier).useFood(), isTrue);
        async.elapse(const Duration(milliseconds: 500));
      }
      expect(repo.feeds, isEmpty);
      async.elapse(const Duration(seconds: 3));
      expect(repo.feeds, [3]);
      expect(repo.food, 17);
    });
  });

  test('펫 상태와 오늘 받은 미션은 다시 켜도 남는다', () {
    final repo = _FakeWalletRepo();
    final local = MemoryLocalStore();
    final day = MemoryDayStore();
    final first = make(repo, local, day);
    // 서버 회원은 처음부터 키운다
    expect(first.read(petProvider).totalFed, 0);
    // 막 데려온 펫은 배고파한다 (방금 먹었다고 하지 않는다)
    expect(first.read(petProvider).hunger(now), Hunger.hungry);
    expect(first.read(petProvider).fullness(now), 0);
    first.read(walletProvider.notifier).earn(food: 1);
    expect(first.read(petProvider.notifier).feed(), isTrue);
    first.read(claimedMissionsProvider.notifier).claim('steps-5000', 3);

    final again = make(repo, local, day);
    final pet = again.read(petProvider);
    expect(pet.totalFed, 1);
    expect(pet.hunger(now), Hunger.full);
    expect(pet.fedOn(now), 1);
    expect(again.read(claimedMissionsProvider), {'steps-5000'});
  });

  test('서버 회원에게는 시안 예시 기프티콘·광고 횟수를 보이지 않는다', () {
    final c = make(_FakeWalletRepo(), MemoryLocalStore(), MemoryDayStore());
    final coupons = c.read(couponProvider);
    expect(coupons.coupons, isEmpty);
    expect(coupons.deliveries, isEmpty);
    final ads = c.read(adProvider);
    expect(ads.watchedToday, 0);
    expect(ads.remaining(now), Duration.zero);
  });

  test('오늘 본 광고 횟수는 다시 켜도 남는다', () {
    final repo = _FakeWalletRepo();
    final local = MemoryLocalStore();
    final day = MemoryDayStore();
    final first = make(repo, local, day);
    first.read(adProvider.notifier).completeWatch();

    final again = make(repo, local, day);
    expect(again.read(adProvider).watchedToday, 1);
    expect(again.read(adProvider).remaining(now), adCooldown);
  });

  test('기기에만 있는 적립도 모은 포인트에 센다', () {
    final c = make(_FakeWalletRepo(), MemoryLocalStore(), MemoryDayStore());
    c.read(walletProvider);
    final wallet = c.read(walletProvider.notifier)
      ..earn(points: 3, title: PointTitle.adBonus)
      ..earn(points: 1, title: PointTitle.attendance, onServer: true);
    expect(wallet.pendingEarned, 3);
  });
}
