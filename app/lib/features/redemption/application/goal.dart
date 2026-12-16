import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 목표 상품 (기획서 3-2). 상품 상세에서 "목표로 정하기", 홈 포인트 카드에 진행을 보여 준다.
/// 교환하면 비운다. 서버 연동 때 프로필에 저장한다.
class GoalController extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String productId) {
    state = productId;
    ref.read(goalReachedProvider.notifier).clear();
  }

  void clear() => state = null;

  /// 목표 상품을 교환했으면 비운다
  void exchanged(String productId) {
    if (state != productId) return;
    state = null;
    ref.read(goalReachedProvider.notifier).reached(productId);
  }
}

/// 방금 교환한 목표 상품 (기획서 3-2 "목표 상품 다음 단계").
/// 홈 포인트 카드가 `다음 목표를 골라 볼까요?` 를 보여 주고, 새 목표를 정하면 비운다.
class GoalReachedController extends Notifier<String?> {
  @override
  String? build() => null;

  void reached(String productId) => state = productId;

  void clear() => state = null;
}

final goalReachedProvider = NotifierProvider<GoalReachedController, String?>(
  GoalReachedController.new,
);

final goalProvider = NotifierProvider<GoalController, String?>(
  GoalController.new,
);

/// 교환 조건 (기획서 3-8). 포인트 말고도 서버가 막을 수 있다.
/// - [needAds]: 받은 보상만큼 광고를 봐 준 분께 먼저 보낸다 (#8)
/// - [closedToday]: 오늘 처리량이 다 찼다. 신청은 받고 처리만 내일
enum ExchangeGate { open, needAds, closedToday }

class ExchangeGateState {
  const ExchangeGateState(this.gate, {this.adsNeeded = 0});

  final ExchangeGate gate;

  /// [ExchangeGate.needAds] 일 때 더 봐야 하는 광고 수
  final int adsNeeded;
}

/// 지금은 서버 판단이 없어 늘 열려 있다. 서버 연동 때 교환 조건 RPC 결과로 바꾼다.
final exchangeGateProvider = Provider<ExchangeGateState>(
  (ref) => const ExchangeGateState(ExchangeGate.open),
);

/// 지금 포인트에 [earn]을 더하면 목표 상품 값의 몇 %인지 (내림, 100 미만)
int goalPercentAfter({
  required int points,
  required int earn,
  required int price,
}) {
  final p = ((points + earn) * 100) ~/ price;
  return p.clamp(0, 99);
}
