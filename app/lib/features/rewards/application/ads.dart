import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import 'wallet.dart';

const adDailyLimit = 10;
const adCooldown = Duration(minutes: 5);

/// 보너스 확률표 (시안 예시). 실제 확률·지급은 서버가 정한다.
const adBonusOdds = [
  (label: '1P', percent: 50),
  (label: '2~3P', percent: 30),
  (label: '5P', percent: 15),
  (label: '10P', percent: 5),
];

class AdState {
  const AdState({
    required this.watchedToday,
    required this.nextAvailableAt,
    this.lastBonus,
  });

  final int watchedToday;
  final DateTime? nextAvailableAt;

  /// 마지막으로 받은 보너스 포인트
  final int? lastBonus;

  bool get reachedLimit => watchedToday >= adDailyLimit;

  Duration remaining(DateTime now) {
    final next = nextAvailableAt;
    if (next == null || !next.isAfter(now)) return Duration.zero;
    return next.difference(now);
  }
}

class AdController extends Notifier<AdState> {
  @override
  AdState build() {
    final now = ref.read(clockProvider)();
    return AdState(
      watchedToday: 3,
      nextAvailableAt: now.add(const Duration(minutes: 4, seconds: 12)),
    );
  }

  bool canWatch() {
    final now = ref.read(clockProvider)();
    return !state.reachedLimit && state.remaining(now) == Duration.zero;
  }

  /// 광고 시청 완료 처리 (예시: 5P + 먹이 1개).
  /// 실제로는 광고 SDK 완료 콜백 → 서버 검증 → 지급 결과를 반영한다.
  void completeWatch() {
    const bonus = 5;
    final now = ref.read(clockProvider)();
    state = AdState(
      watchedToday: state.watchedToday + 1,
      nextAvailableAt: now.add(adCooldown),
      lastBonus: bonus,
    );
    ref
        .read(walletProvider.notifier)
        .earn(points: bonus, food: 1, title: '광고 보너스');
  }
}

final adProvider = NotifierProvider<AdController, AdState>(AdController.new);
