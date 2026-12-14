import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ads.dart';
import 'wallet.dart';

export 'reward_rules.dart';

/// 룰렛 칸. 그림에 보이는 칸이고, 당첨 확률은 [rouletteOdds] 가 정한다.
const rouletteSlots = [1, 2, 1, 3, 1, 5, 2, rouletteJackpot];

/// 당첨 확률 (기대값 약 2P, 가끔 50P). 실제 확률·지급은 서버가 정한다.
const rouletteOdds = [
  (points: 1, percent: 63),
  (points: 2, percent: 25),
  (points: 3, percent: 8),
  (points: 5, percent: 3),
  (points: rouletteJackpot, percent: 1),
];

/// 광고 보고 더 돌릴 수 있는 횟수 (임시. 운영 기획에 횟수가 없어 정해야 한다)
const rouletteAdSpinLimit = 1;

class RouletteState {
  const RouletteState({
    this.freeUsed = false,
    this.adSpins = 0,
    this.lastPoints,
    this.interstitialShown = false,
  });

  /// 오늘 무료 1회를 썼는지
  final bool freeUsed;

  /// 오늘 광고 보고 돌린 횟수
  final int adSpins;

  /// 마지막 당첨 포인트
  final int? lastPoints;

  /// 결과 뒤 전면 광고를 오늘 이미 보여 줬는지 (하루 1회)
  final bool interstitialShown;

  bool get canSpinWithAd => adSpins < rouletteAdSpinLimit;
}

class RouletteController extends Notifier<RouletteState> {
  @override
  RouletteState build() => const RouletteState();

  /// 오늘의 미션(광고 10회)을 다 했고 무료 1회가 남았는지
  bool get hasFreeSpin =>
      !state.freeUsed && ref.read(adProvider).watchedToday >= adDailyLimit;

  /// 한 번 돌린다. 무료 1회가 있으면 그것부터, 없으면 광고 1회를 보고 돌린다.
  /// 돌릴 수 없으면 null.
  /// 실제로는 서버가 결과를 정하고, 결과 뒤 하루 1회 전면 광고를 띄운다.
  int? spin() {
    final free = hasFreeSpin;
    if (!free && !state.canSpinWithAd) return null;
    final points = ref.read(rouletteRollProvider)();
    state = RouletteState(
      freeUsed: state.freeUsed || free,
      adSpins: free ? state.adSpins : state.adSpins + 1,
      lastPoints: points,
      interstitialShown: state.interstitialShown,
    );
    ref
        .read(walletProvider.notifier)
        .earn(points: points, title: PointTitle.roulette);
    return points;
  }

  /// 결과 뒤 전면 광고를 띄울 차례인지. 하루 처음 한 번만 true 를 주고 표시한다.
  bool takeInterstitial() {
    if (state.interstitialShown) return false;
    state = RouletteState(
      freeUsed: state.freeUsed,
      adSpins: state.adSpins,
      lastPoints: state.lastPoints,
      interstitialShown: true,
    );
    return true;
  }
}

final rouletteProvider = NotifierProvider<RouletteController, RouletteState>(
  RouletteController.new,
);

/// 확률표대로 당첨 포인트를 뽑는다 (서버 연동 전 예시). 테스트에서 바꿔 끼운다.
final rouletteRollProvider = Provider<int Function()>((ref) {
  final random = math.Random();
  return () {
    var roll = random.nextInt(100);
    for (final o in rouletteOdds) {
      if (roll < o.percent) return o.points;
      roll -= o.percent;
    }
    return rouletteOdds.first.points;
  };
});
