import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/session/session.dart';
import '../data/wallet_repository.dart';
import 'reward_rules.dart';

/// 포인트(교환용)와 먹이(육성 재화). DB 의 point / care 지갑에 해당한다.
///
/// 서버가 있으면 로그인한 회원의 잔액·내역을 DB 에서 읽는다.
/// 서버가 없으면(테스트, SUPABASE_URL 미설정) 시안 예시 값으로 시작한다.
/// [WalletController.earn] 등 앱 안 지급은 아직 서버에 저장되지 않는다
/// (포인트 지급은 광고 공급사 검증 뒤 서버가 한다).
/// 포인트 내역 항목 이름. 화면마다 다르게 부르지 않도록 여기 것만 쓴다 (기획서 3-7).
abstract final class PointTitle {
  static const attendance = '출석';
  static const attendanceBox = '출석 상자';
  static const quiz = '퀴즈';
  static const adBonus = '광고 보너스';
  static const missionBox = '미션 상자';
  static const roulette = '룰렛';
  static const station = '충전소';
  static const exchange = '교환';
}

/// [now] 가 속한 달의 (적립 합계, 사용 합계). 사용은 양수로.
(int, int) monthTotals(Iterable<PointEntry> entries, DateTime now) {
  var earned = 0;
  var spent = 0;
  for (final e in entries) {
    if (e.at.year != now.year || e.at.month != now.month) continue;
    e.points > 0 ? earned += e.points : spent -= e.points;
  }
  return (earned, spent);
}

/// 포인트 내역 한 줄
class PointEntry {
  const PointEntry({
    required this.at,
    required this.title,
    required this.points,
    this.detail,
  });

  final DateTime at;

  /// 항목 이름 ([PointTitle])
  final String title;

  /// 무엇을 했는지 한마디 (예: 교환한 상품, 충전소 미션). 시간 옆에 작게.
  final String? detail;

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
    this.expiringPoints = 0,
    this.expiringOn,
    this.monthEarned = 0,
    this.monthSpent = 0,
  });

  /// 서버 연동 전 첫 화면에 쓰는 빈 지갑
  const WalletState.empty()
    : this(points: 0, pointsToday: 0, food: 0, foodToday: 0);

  final int points;
  final int pointsToday;

  /// 남은 먹이
  final int food;

  /// 오늘 모은 먹이
  final int foodToday;

  /// 곧 사라질 포인트. 소멸 정책이 서버에 생기기 전까지 서버 지갑은 0.
  final int expiringPoints;
  final DateTime? expiringOn;

  /// 이번 달 적립 합계 (확정안 3-4)
  final int monthEarned;

  /// 이번 달 사용 합계 (양수)
  final int monthSpent;

  /// "OOP는 O월 O일에 사라져요" 안내를 보일지
  bool get hasExpiring => expiringPoints > 0 && expiringOn != null;

  /// 최근 것이 앞
  final List<PointEntry> history;

  WalletState copyWith({
    List<PointEntry>? history,
    int? points,
    int? pointsToday,
    int? food,
    int? foodToday,
    int? monthEarned,
    int? monthSpent,
  }) {
    return WalletState(
      monthEarned: monthEarned ?? this.monthEarned,
      monthSpent: monthSpent ?? this.monthSpent,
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

class WalletController extends Notifier<WalletState> {
  @override
  WalletState build() {
    final repo = ref.watch(walletRepositoryProvider);
    if (repo == null) return _sample();

    // 로그인·로그아웃하면 다시 읽는다
    final loggedIn = ref.watch(sessionProvider.select((s) => s.loggedIn));
    if (loggedIn) unawaited(_load(repo));
    return const WalletState.empty();
  }

  /// 서버 잔액·내역을 다시 읽는다
  Future<void> refresh() async {
    final repo = ref.read(walletRepositoryProvider);
    if (repo != null) await _load(repo);
  }

  Future<void> _load(WalletRepository repo) async {
    try {
      final snap = await repo.load(ref.read(clockProvider)());
      if (!ref.mounted) return;
      state = state.copyWith(
        points: snap.points,
        pointsToday: snap.pointsToday,
        food: snap.food,
        foodToday: snap.foodToday,
        history: snap.history,
        monthEarned: snap.monthEarned,
        monthSpent: snap.monthSpent,
      );
    } catch (e) {
      debugPrint('[wallet] 지갑을 읽지 못했어요: $e');
    }
  }

  WalletState _sample() {
    final now = ref.read(clockProvider)();
    final today = DateTime(now.year, now.month, now.day, 9, 12);
    DateTime daysAgo(int d, int h, int m) =>
        DateTime(now.year, now.month, now.day - d, h, m);
    final history = _sampleHistory(today, daysAgo);
    final (earned, spent) = monthTotals(history, now);
    return WalletState(
      monthEarned: earned,
      monthSpent: spent,
      history: history,
      points: 12480,
      pointsToday: 5,
      food: 12,
      foodToday: 6,
      expiringPoints: 320,
      expiringOn: DateTime(2027, 1, 31),
    );
  }

  // 보상 규칙(reward_rules.dart)에 맞춘 샘플 내역 (오늘 +5P)
  List<PointEntry> _sampleHistory(
    DateTime today,
    DateTime Function(int, int, int) daysAgo,
  ) => [
    PointEntry(
      at: today.add(const Duration(minutes: 40)),
      title: PointTitle.adBonus,
      points: 3,
    ),
    PointEntry(
      at: today.add(const Duration(minutes: 22)),
      title: PointTitle.quiz,
      detail: '오늘의 퀴즈',
      points: quizPoints,
    ),
    PointEntry(
      at: today,
      title: PointTitle.attendance,
      points: attendancePoints,
    ),
    PointEntry(at: daysAgo(1, 21, 4), title: PointTitle.adBonus, points: 2),
    PointEntry(
      at: daysAgo(1, 8, 30),
      title: PointTitle.attendance,
      points: attendancePoints,
    ),
    PointEntry(
      at: daysAgo(2, 19, 45),
      title: PointTitle.exchange,
      detail: '카페 라떼 T',
      points: -5200,
    ),
    PointEntry(
      at: daysAgo(2, 12, 10),
      title: PointTitle.station,
      detail: '펫보험 무료 견적 받기',
      points: 3000,
    ),
    PointEntry(
      at: daysAgo(2, 8, 2),
      title: PointTitle.attendance,
      points: attendancePoints,
    ),
  ];

  void earn({int points = 0, int food = 0, String? title, String? detail}) {
    state = state.copyWith(
      points: state.points + points,
      pointsToday: state.pointsToday + points,
      food: state.food + food,
      foodToday: state.foodToday + food,
      monthEarned: state.monthEarned + points,
      history: points == 0
          ? null
          : [_entry(title ?? '적립', points, detail), ...state.history],
    );
  }

  /// 포인트가 부족하면 false
  bool spendPoints(int amount, {String title = '포인트 사용', String? detail}) {
    if (state.points < amount) return false;
    state = state.copyWith(
      points: state.points - amount,
      monthSpent: state.monthSpent + amount,
      history: [_entry(title, -amount, detail), ...state.history],
    );
    return true;
  }

  PointEntry _entry(String title, int points, String? detail) => PointEntry(
    at: ref.read(clockProvider)(),
    title: title,
    points: points,
    detail: detail,
  );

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
