import 'package:duck_app/features/rewards/application/ads.dart';
import 'package:duck_app/features/rewards/application/roulette.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProviderContainer make() {
    final c = ProviderContainer(
      overrides: [
        adBonusRollProvider.overrideWithValue(() => 2),
        rouletteRollProvider.overrideWithValue(() => rouletteJackpot),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('광고 1회마다 확률표 포인트와 먹이 10개를 받는다', () {
    final c = make();
    final before = c.read(walletProvider);
    c.read(adProvider.notifier).completeWatch();
    final after = c.read(walletProvider);
    expect(after.points - before.points, 2);
    expect(after.food - before.food, adFood);
  });

  test('오늘의 미션을 다 하기 전에는 무료 룰렛이 없다', () {
    final c = make();
    expect(c.read(rouletteProvider.notifier).hasFreeSpin, isFalse);
  });

  test('광고 10회를 다 보면 무료 1회, 그다음은 광고로 정해진 횟수만', () {
    final c = make();
    final ads = c.read(adProvider.notifier);
    while (c.read(adProvider).watchedToday < adDailyLimit) {
      ads.completeWatch();
    }
    final roulette = c.read(rouletteProvider.notifier);
    expect(roulette.hasFreeSpin, isTrue);

    final before = c.read(walletProvider).points;
    expect(roulette.spin(), rouletteJackpot);
    expect(c.read(walletProvider).points - before, rouletteJackpot);
    expect(roulette.hasFreeSpin, isFalse);

    for (var i = 0; i < rouletteAdSpinLimit; i++) {
      expect(roulette.spin(), isNotNull);
    }
    expect(roulette.spin(), isNull);
  });

  test('결과 뒤 전면 광고는 하루 한 번만', () {
    final c = make();
    final roulette = c.read(rouletteProvider.notifier);
    expect(roulette.takeInterstitial(), isTrue);
    expect(roulette.takeInterstitial(), isFalse);
  });

  test('확률표 기대값은 약 2P', () {
    double expected(Iterable<({int points, int percent})> odds) =>
        odds.fold(0.0, (s, o) => s + o.points * o.percent / 100);
    expect(
      expected(adBonusOdds.map((o) => (points: o.points, percent: o.percent))),
      closeTo(2, 0.1),
    );
    expect(expected(rouletteOdds), closeTo(2, 0.1));
    expect(adBonusOdds.fold(0, (s, o) => s + o.percent), 100);
    expect(rouletteOdds.fold(0, (s, o) => s + o.percent), 100);
  });
}
