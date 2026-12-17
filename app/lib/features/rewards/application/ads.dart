import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import 'reward_rules.dart';
import 'wallet.dart';
import '../../../core/storage/day_store.dart';
import '../data/wallet_repository.dart';

export 'reward_rules.dart';

const adCooldown = Duration(minutes: 5);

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
  /// 오늘 본 횟수와 다음에 볼 수 있는 때 (같은 날 다시 켜도 이어진다)
  static const _key = 'ads';

  @override
  AdState build() {
    final now = ref.read(clockProvider)();
    // 서버 회원은 0번부터. 시안 예시(3번 봄, 4분 남음)는 둘러보기·테스트용
    if (ref.read(walletRepositoryProvider) != null) {
      final saved = ref.read(dayStoreProvider).read(_key, now)?.split('|');
      return AdState(
        watchedToday: int.tryParse(saved?.first ?? '') ?? 0,
        nextAvailableAt: saved == null || saved.length < 2
            ? null
            : DateTime.tryParse(saved[1]),
      );
    }
    return AdState(
      watchedToday: 3,
      nextAvailableAt: now.add(const Duration(minutes: 4, seconds: 12)),
    );
  }

  bool canWatch() {
    final now = ref.read(clockProvider)();
    return !state.reachedLimit && state.remaining(now) == Duration.zero;
  }

  /// 광고 시청 완료 처리 (확률표대로 1~10P + 먹이 10개).
  /// 실제로는 광고 SDK 완료 콜백 → 서버 검증 → 지급 결과를 반영한다.
  void completeWatch() {
    final bonus = ref.read(adBonusRollProvider)();
    final now = ref.read(clockProvider)();
    state = AdState(
      watchedToday: state.watchedToday + 1,
      nextAvailableAt: now.add(adCooldown),
      lastBonus: bonus,
    );
    ref
        .read(dayStoreProvider)
        .write(
          _key,
          '${state.watchedToday}|${state.nextAvailableAt!.toIso8601String()}',
          now,
        );
    ref
        .read(walletProvider.notifier)
        .earn(
          points: bonus,
          food: adFood,
          title: PointTitle.adBonus,
          foodKind: FoodKind.ad,
        );
  }
}

final adProvider = NotifierProvider<AdController, AdState>(AdController.new);

/// 확률표대로 보너스 포인트를 뽑는다 (서버 연동 전 예시). 테스트에서 바꿔 끼운다.
final adBonusRollProvider = Provider<int Function()>((ref) {
  final random = math.Random();
  return () {
    var roll = random.nextInt(100);
    for (final o in adBonusOdds) {
      if (roll < o.percent) return o.points;
      roll -= o.percent;
    }
    return adBonusOdds.first.points;
  };
});
