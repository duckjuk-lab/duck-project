import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/affection_repository.dart';

/// 애정도 (기획서 3-2, 로드맵 "애정도 레벨"): 먹이 성장과 별개인 두 번째 성장.
///
/// 개발 제안 (논의 필요):
/// - 놀아주기(펫 방의 "놀아주기")로만 오른다. 한 번에 1, 하루 [affectionDailyPlays]번까지.
/// - 먹이·포인트를 주지 않는다. 레벨이 오르면 칭호가 바뀐다 (새 동작·대사는 그림·문구가 생기면 붙인다).
/// - 레벨 기준은 매일 5번 놀면 20일에 최고 레벨 (다 키우는 약 2~3주와 비슷하게).
/// - 애정도는 그 펫 것이다. 다 키우면 칭호는 도감에 남고, 새 친구는 처음부터 쌓는다.

/// 하루에 놀아 줄 수 있는 횟수
const affectionDailyPlays = 5;

/// 레벨 칭호와 그 레벨이 되는 애정도
const affectionLevels = [
  (title: '낯가림', from: 0),
  (title: '친구', from: 10),
  (title: '단짝', from: 30),
  (title: '가족', from: 60),
  (title: '영원한 짝꿍', from: 100),
];

class AffectionState {
  const AffectionState({this.points = 0, this.playsToday = 0, this.playedOn});

  final int points;

  /// [playedOn] 날에 놀아 준 횟수
  final int playsToday;
  final DateTime? playedOn;

  /// 1부터
  int get level {
    var l = 1;
    for (final (i, lv) in affectionLevels.indexed) {
      if (points >= lv.from) l = i + 1;
    }
    return l;
  }

  String get title => affectionLevels[level - 1].title;

  bool get maxLevel => level == affectionLevels.length;

  /// 다음 레벨까지 진행도 0~1 (최고 레벨이면 1)
  double get progress {
    if (maxLevel) return 1;
    final from = affectionLevels[level - 1].from;
    final to = affectionLevels[level].from;
    return (points - from) / (to - from);
  }

  /// 다음 레벨까지 남은 애정도
  int get toNext => maxLevel ? 0 : affectionLevels[level].from - points;

  int playsOn(DateTime now) {
    final d = playedOn;
    final same =
        d != null &&
        d.year == now.year &&
        d.month == now.month &&
        d.day == now.day;
    return same ? playsToday : 0;
  }

  int playsLeft(DateTime now) => affectionDailyPlays - playsOn(now);
}

class AffectionController extends Notifier<AffectionState> {
  /// 서버에 남은 애정도. 서버 없이 볼 때는 예시(친구 레벨, 오늘 2번 놀았다).
  @override
  AffectionState build() {
    if (ref.watch(affectionRepositoryProvider) == null) {
      return AffectionState(
        points: 18,
        playsToday: 2,
        playedOn: ref.read(clockProvider)(),
      );
    }
    return ref.watch(remoteAffectionProvider).value ?? const AffectionState();
  }

  /// 서버에 보내고, 실패하면 서버 값으로 다시 맞춘다 (화면은 먼저 바뀐다)
  void _sync(Future<void> Function(AffectionRepository repo) send) {
    final repo = ref.read(affectionRepositoryProvider);
    if (repo == null) return;
    unawaited(
      send(repo).catchError((Object e) {
        debugPrint('[affection] 서버 저장 실패: $e');
        ref.invalidate(remoteAffectionProvider);
      }),
    );
  }

  /// 새 친구를 데려오면 처음부터 (오늘 놀아 준 횟수는 그대로)
  void reset() {
    state = AffectionState(
      points: 0,
      playsToday: state.playsToday,
      playedOn: state.playedOn,
    );
    _sync((repo) => repo.reset());
  }

  /// 놀아 주기. 오늘 횟수를 다 썼으면 null, 아니면 레벨이 올랐는지.
  bool? play() {
    final now = ref.read(clockProvider)();
    if (state.playsLeft(now) <= 0) return null;
    final before = state.level;
    state = AffectionState(
      points: state.points + 1,
      playsToday: state.playsOn(now) + 1,
      playedOn: now,
    );
    _sync((repo) => repo.play());
    return state.level > before;
  }
}

final affectionProvider = NotifierProvider<AffectionController, AffectionState>(
  AffectionController.new,
);
