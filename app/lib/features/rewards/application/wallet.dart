import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';

/// 포인트(교환용)와 먹이(육성 재화). DB 의 point / care 지갑에 해당한다.
///
/// 지금은 시안 예시 값으로 시작하는 로컬 상태다. 서버 연동 시 지급·차감은
/// 서버 RPC 결과로만 바꾸고, 여기서는 받은 잔액을 반영만 한다.
/// 포인트 내역 한 줄
class PointEntry {
  const PointEntry({
    required this.at,
    required this.title,
    required this.points,
  });

  final DateTime at;
  final String title;

  /// 적립은 +, 사용은 -
  final int points;
}

class WalletState {
  const WalletState({
    this.history = const [],
    required this.points,
    required this.pointsToday,
    required this.food,
    required this.foodToday,
    required this.expiringPoints,
    required this.expiringOn,
  });

  final int points;
  final int pointsToday;

  /// 남은 먹이
  final int food;

  /// 오늘 모은 먹이 (10개 모으면 성장 한 칸)
  final int foodToday;
  final int expiringPoints;
  final DateTime expiringOn;

  /// 최근 것이 앞
  final List<PointEntry> history;

  WalletState copyWith({
    List<PointEntry>? history,
    int? points,
    int? pointsToday,
    int? food,
    int? foodToday,
  }) {
    return WalletState(
      points: points ?? this.points,
      pointsToday: pointsToday ?? this.pointsToday,
      food: food ?? this.food,
      foodToday: foodToday ?? this.foodToday,
      expiringPoints: expiringPoints,
      expiringOn: expiringOn,
      history: history ?? this.history,
    );
  }
}

const dailyFoodGoal = 10;

class WalletController extends Notifier<WalletState> {
  @override
  WalletState build() {
    final now = ref.read(clockProvider)();
    final today = DateTime(now.year, now.month, now.day, 9, 12);
    DateTime daysAgo(int d, int h, int m) =>
        DateTime(now.year, now.month, now.day - d, h, m);
    return WalletState(
      points: 12480,
      pointsToday: 18,
      food: 12,
      foodToday: 6,
      expiringPoints: 320,
      expiringOn: DateTime(2027, 1, 31),
      // 시안 예시와 맞춘 샘플 내역 (오늘 +18P)
      history: [
        PointEntry(
          at: today.add(const Duration(minutes: 40)),
          title: '광고 보너스',
          points: 3,
        ),
        PointEntry(
          at: today.add(const Duration(minutes: 22)),
          title: '오늘의 퀴즈',
          points: 10,
        ),
        PointEntry(at: today, title: '출석체크', points: 5),
        PointEntry(at: daysAgo(1, 21, 4), title: '광고 보너스', points: 2),
        PointEntry(at: daysAgo(1, 8, 30), title: '출석체크', points: 5),
        PointEntry(at: daysAgo(2, 19, 45), title: '카페 라떼 T 교환', points: -5200),
        PointEntry(at: daysAgo(2, 12, 10), title: '펫보험 무료 견적 받기', points: 3000),
        PointEntry(at: daysAgo(2, 8, 2), title: '출석체크', points: 5),
      ],
    );
  }

  void earn({int points = 0, int food = 0, String? title}) {
    state = state.copyWith(
      points: state.points + points,
      pointsToday: state.pointsToday + points,
      food: state.food + food,
      foodToday: state.foodToday + food,
      history: points == 0
          ? null
          : [_entry(title ?? '적립', points), ...state.history],
    );
  }

  /// 포인트가 부족하면 false
  bool spendPoints(int amount, {String title = '포인트 사용'}) {
    if (state.points < amount) return false;
    state = state.copyWith(
      points: state.points - amount,
      history: [_entry(title, -amount), ...state.history],
    );
    return true;
  }

  PointEntry _entry(String title, int points) =>
      PointEntry(at: ref.read(clockProvider)(), title: title, points: points);

  /// 먹이가 없으면 false
  bool useFood() {
    if (state.food <= 0) return false;
    state = state.copyWith(food: state.food - 1);
    return true;
  }
}

final walletProvider = NotifierProvider<WalletController, WalletState>(
  WalletController.new,
);
