import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/session/session.dart';
import '../../../core/storage/local_store.dart';

import 'package:uuid/uuid.dart';

import '../data/wallet_repository.dart';
import 'reward_rules.dart';

/// 포인트(교환용)와 먹이(육성 재화). DB 의 point / care 지갑에 해당한다.
///
/// 서버가 있으면 로그인한 회원의 잔액·내역을 DB 에서 읽는다.
/// 서버가 없으면(테스트, SUPABASE_URL 미설정) 시안 예시 값으로 시작한다.
/// 출석 보상과 먹이는 서버가 지급·차감한다. 광고·퀴즈 포인트는 광고 검증(SSV)이
/// 생기기 전까지 이 기기에 남겨 서버 잔액에 더해 보여 준다 ([pendingPointsKey]).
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

/// 서버가 하루 한도 안에서 주는 먹이 종류 (claim_food)
enum FoodKind {
  quiz('quiz'),
  todayBox('today_box'),
  steps('steps'),
  ad('ad'),
  missionBox('mission_box');

  const FoodKind(this.server);
  final String server;
}

/// 서버에 아직 없는 포인트 적립·사용을 남기는 기기 저장소 키
const pendingPointsKey = 'wallet.pending';

/// 먹이 주기를 모아서 보내기까지 기다리는 시간 (원장 줄 수를 줄인다)
const _feedBatchDelay = Duration(seconds: 2);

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

  Map<String, Object?> toJson() => {
    'at': at.toIso8601String(),
    'title': title,
    'detail': ?detail,
    'points': points,
  };

  static PointEntry fromJson(Map<String, Object?> j) => PointEntry(
    at: DateTime.parse(j['at']! as String),
    title: j['title']! as String,
    detail: j['detail'] as String?,
    points: (j['points']! as num).toInt(),
  );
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
  /// 서버에 아직 없는 포인트 적립·사용 (최근 것이 앞)
  List<PointEntry> _pending = const [];

  /// 응답을 기다리는 먹이 받기 수. 그동안 읽은 서버 값은 쓰지 않는다 (먹이가 줄었다 늘었다 하지 않게).
  int _claiming = 0;

  /// 아직 서버에서 빠지지 않은 먹이 주기 (모으는 중 + 보내는 중)
  int _queuedFeeds = 0;
  int _sendingFeeds = 0;
  Timer? _feedTimer;

  @override
  WalletState build() {
    final repo = ref.watch(walletRepositoryProvider);
    if (repo == null) return _sample();
    _pending = _readPending();
    ref.onDispose(() {
      _feedTimer?.cancel();
      _feedTimer = null;
    });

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
      final now = ref.read(clockProvider)();
      final snap = await repo.load(now);
      if (!ref.mounted || _claiming > 0) return;
      // 서버 잔액 + 이 기기에만 있는 포인트
      var points = snap.points;
      var pointsToday = snap.pointsToday;
      var monthEarned = snap.monthEarned;
      var monthSpent = snap.monthSpent;
      for (final e in _pending) {
        points += e.points;
        final thisMonth = e.at.year == now.year && e.at.month == now.month;
        if (e.points > 0) {
          if (_sameDay(e.at, now)) pointsToday += e.points;
          if (thisMonth) monthEarned += e.points;
        } else if (thisMonth) {
          monthSpent -= e.points;
        }
      }
      final history = [...snap.history, ..._pending]
        ..sort((a, b) => b.at.compareTo(a.at));
      state = state.copyWith(
        points: math.max(0, points),
        pointsToday: pointsToday,
        food: math.max(0, snap.food - _queuedFeeds - _sendingFeeds),
        foodToday: snap.foodToday,
        history: history,
        monthEarned: monthEarned,
        monthSpent: monthSpent,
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

  /// 적립. 화면에는 바로 더한다.
  /// 서버가 있으면: [onServer] 면 서버가 이미 함께 준 보상(출석)이라 따로 보내지 않고,
  /// 먹이는 [foodKind] 로 서버에서 받으며, 그 밖의 포인트는 이 기기에 남긴다.
  void earn({
    int points = 0,
    int food = 0,
    String? title,
    String? detail,
    FoodKind? foodKind,
    bool onServer = false,
  }) {
    final entry = points == 0 ? null : _entry(title ?? '적립', points, detail);
    state = state.copyWith(
      points: state.points + points,
      pointsToday: state.pointsToday + points,
      food: state.food + food,
      foodToday: state.foodToday + food,
      monthEarned: state.monthEarned + points,
      history: entry == null ? null : [entry, ...state.history],
    );
    final repo = ref.read(walletRepositoryProvider);
    if (repo == null || onServer) return;
    if (entry != null) _addPending(entry);
    if (food > 0 && foodKind != null) {
      _claiming++;
      unawaited(
        repo
            .claimFood(foodKind)
            .then<void>((_) {})
            .catchError((Object e) => debugPrint('[wallet] 먹이 받기 실패: $e'))
            .whenComplete(() {
              _claiming--;
              if (ref.mounted && _claiming == 0) unawaited(refresh());
            }),
      );
    }
  }

  /// 교환에 쓸 수 있는 포인트: 서버 잔액만 (기기에만 있는 포인트는 광고 검증 뒤에 쓸 수 있다)
  int get exchangeablePoints =>
      state.points - _pending.fold(0, (s, e) => s + e.points);

  /// 이 기기에만 있는 적립 합계 (모은 포인트에 더한다)
  int get pendingEarned =>
      _pending.where((e) => e.points > 0).fold(0, (s, e) => s + e.points);

  List<PointEntry> _readPending() {
    final raw = ref.read(localStoreProvider).read(pendingPointsKey);
    if (raw == null) return const [];
    try {
      return [
        for (final j in jsonDecode(raw) as List)
          PointEntry.fromJson((j as Map).cast<String, Object?>()),
      ];
    } catch (e) {
      debugPrint('[wallet] 기기 적립 기록을 읽지 못했어요: $e');
      return const [];
    }
  }

  void _addPending(PointEntry entry) {
    _pending = [entry, ..._pending];
    ref
        .read(localStoreProvider)
        .write(
          pendingPointsKey,
          jsonEncode([for (final e in _pending) e.toJson()]),
        );
  }

  /// 포인트가 부족하면 false
  bool spendPoints(int amount, {String title = '포인트 사용', String? detail}) {
    if (state.points < amount) return false;
    final entry = _entry(title, -amount, detail);
    state = state.copyWith(
      points: state.points - amount,
      monthSpent: state.monthSpent + amount,
      history: [entry, ...state.history],
    );
    // 교환이 서버(request_redemption)로 옮겨지기 전까지 사용도 이 기기에 남긴다
    if (ref.read(walletRepositoryProvider) != null) _addPending(entry);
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
    if (ref.read(walletRepositoryProvider) != null) {
      // 연달아 주는 먹이는 모아서 한 번에 보낸다
      _queuedFeeds++;
      _feedTimer?.cancel();
      _feedTimer = Timer(_feedBatchDelay, () => unawaited(_sendFeeds()));
    }
    return true;
  }

  Future<void> _sendFeeds() async {
    final repo = ref.read(walletRepositoryProvider);
    final count = _queuedFeeds;
    if (repo == null || count == 0) return;
    _queuedFeeds = 0;
    _sendingFeeds += count;
    try {
      await repo.feedPet(count, const Uuid().v4());
    } catch (e) {
      debugPrint('[wallet] 먹이 주기 저장 실패: $e');
      _sendingFeeds -= count;
      // 서버 값으로 다시 맞춘다
      if (ref.mounted) await refresh();
      return;
    }
    _sendingFeeds -= count;
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

final walletProvider = NotifierProvider<WalletController, WalletState>(
  WalletController.new,
);
