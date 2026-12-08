import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 포인트(교환용)와 먹이(육성 재화). DB 의 point / care 지갑에 해당한다.
///
/// 지금은 시안 예시 값으로 시작하는 로컬 상태다. 서버 연동 시 지급·차감은
/// 서버 RPC 결과로만 바꾸고, 여기서는 받은 잔액을 반영만 한다.
class WalletState {
  const WalletState({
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

  WalletState copyWith({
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
    );
  }
}

const dailyFoodGoal = 10;

class WalletController extends Notifier<WalletState> {
  @override
  WalletState build() => WalletState(
    points: 12480,
    pointsToday: 18,
    food: 12,
    foodToday: 6,
    expiringPoints: 320,
    expiringOn: DateTime(2027, 1, 31),
  );

  void earn({int points = 0, int food = 0}) {
    state = state.copyWith(
      points: state.points + points,
      pointsToday: state.pointsToday + points,
      food: state.food + food,
      foodToday: state.foodToday + food,
    );
  }

  /// 포인트가 부족하면 false
  bool spendPoints(int amount) {
    if (state.points < amount) return false;
    state = state.copyWith(points: state.points - amount);
    return true;
  }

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
