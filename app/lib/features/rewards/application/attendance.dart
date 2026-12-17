import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import 'reward_rules.dart';
import 'wallet.dart';
import '../../pet/application/decor_rewards.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/attendance_repository.dart';
import '../../pet/application/decor.dart';

export 'reward_rules.dart';

class AttendanceState {
  const AttendanceState({
    required this.streak,
    required this.attendedToday,
    this.giftDoubled = false,
    this.brokenStreak = 0,
    this.lastProtectedAt,
    this.protectedToday = false,
  });

  /// 이어서 출석한 날 수 (오늘 출석했으면 오늘 포함)
  final int streak;
  final bool attendedToday;

  /// 오늘 상자 포인트를 광고 보고 2배로 받았는지
  final bool giftDoubled;

  /// 어제 하루 빠져서 끊긴 연속 일수. 0이면 끊기지 않았다 (이틀 이상 빠지면 서버가 0으로).
  /// 끊긴 동안 [streak] 은 0 이다.
  final int brokenStreak;

  /// 마지막으로 연속을 지킨 때 ([streakProtectEvery] 에 한 번)
  final DateTime? lastProtectedAt;

  /// 오늘 광고 보고 연속을 지켰는지 (출석 보상 화면 문구)
  final bool protectedToday;

  /// 연속 지키기를 다시 쓸 수 있는 날. null 이면 지금 쓸 수 있다.
  DateTime? nextProtectOn(DateTime now) {
    final last = lastProtectedAt;
    if (last == null) return null;
    final next = DateTime(
      last.year,
      last.month,
      last.day,
    ).add(streakProtectEvery);
    return now.isBefore(next) ? next : null;
  }

  /// 어제 끊긴 연속을 광고 보고 지킬 수 있는지
  bool canProtect(DateTime now) =>
      !attendedToday &&
      brokenStreak >= streakProtectMinDays &&
      nextProtectOn(now) == null;

  /// 오늘 출석으로 상자를 열었는지 (7일째마다)
  bool get giftToday =>
      attendedToday && streak > 0 && streak % attendanceCycle == 0;

  /// 오늘 출석하면 몇 일째인지
  int get nextDay => attendedToday ? streak : streak + 1;

  /// 7일째 선물 상자까지 남은 날 (오늘 출석을 포함해 센다)
  int get daysToGift => attendanceCycle - nextDay;
}

/// 서버 기록을 오늘 기준 화면 상태로 바꾼다.
/// 어제 했으면 이어지고, 어제 하루 빠졌으면 끊긴 연속([brokenStreak])으로, 더 빠졌으면 0.
AttendanceState attendanceFromRecord(AttendanceRecord r, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final last = r.lastDay;
  final gap = last == null
      ? null
      : today.difference(DateTime(last.year, last.month, last.day)).inDays;
  return AttendanceState(
    streak: gap == 0 || gap == 1 ? r.streak : 0,
    attendedToday: gap == 0,
    brokenStreak: gap == 2 ? r.streak : 0,
    lastProtectedAt: r.lastProtectedOn,
  );
}

class AttendanceController extends Notifier<AttendanceState> {
  /// 서버에 남은 출석. 서버 없이 볼 때는 예시(3일 연속, 오늘은 아직).
  @override
  AttendanceState build() {
    if (ref.watch(attendanceRepositoryProvider) == null) {
      return const AttendanceState(streak: 3, attendedToday: false);
    }
    final record = ref.watch(remoteAttendanceProvider).value;
    return attendanceFromRecord(
      record ?? const AttendanceRecord(),
      ref.read(clockProvider)(),
    );
  }

  /// 서버에 보내고, 실패하면 서버 값으로 다시 맞춘다 (화면은 먼저 바뀐다)
  /// 이번 달 20일째면 출석이 서버에 남은 뒤 꾸미기 선물을 받는다 (서버가 출석 일수를 확인한다)
  void _sync({required bool protect, required bool claimMonthly}) {
    final repo = ref.read(attendanceRepositoryProvider);
    if (repo == null) return;
    unawaited(
      repo
          .checkIn(protect: protect)
          .then<void>((_) {
            // 출석 포인트·먹이는 서버가 함께 줬다
            unawaited(ref.read(walletProvider.notifier).refresh());
            if (claimMonthly) {
              syncDecor(ref, (decor) => decor.claimMonthly());
            }
          })
          .catchError((Object e) {
            debugPrint('[attendance] 서버 저장 실패: $e');
            ref.invalidate(remoteAttendanceProvider);
          }),
    );
  }

  /// 출석 처리. 이미 했으면 false. 어제 끊겼으면 1일째부터 새로 시작한다.
  bool attend() => _attend(from: state.streak, protected: false);

  /// 광고 보고 어제 끊긴 연속을 지키고 출석 (기획서 3-2 스트릭 지키기).
  /// 빠진 날 보상은 주지 않고 연속 일수만 잇는다. 못 쓰면 false.
  bool protectAndAttend() {
    final now = ref.read(clockProvider)();
    if (!state.canProtect(now)) return false;
    return _attend(from: state.brokenStreak, protected: true, at: now);
  }

  bool _attend({required int from, required bool protected, DateTime? at}) {
    if (state.attendedToday) return false;
    final streak = from + 1;
    state = AttendanceState(
      streak: streak,
      attendedToday: true,
      lastProtectedAt: protected ? at : state.lastProtectedAt,
      protectedToday: protected,
    );
    // 이번 달 출석 날 수 (20일이면 꾸미기 아이템 선물)
    final monthlyGift = ref.read(monthlyAttendanceProvider.notifier).record();
    _sync(protect: protected, claimMonthly: monthlyGift != null);
    final wallet = ref.read(walletProvider.notifier)
      ..earn(
        points: attendancePoints,
        food: attendanceFood,
        title: PointTitle.attendance,
        onServer: true,
      );
    if (streak % attendanceCycle == 0) {
      wallet.earn(
        points: attendanceGiftPoints,
        title: PointTitle.attendanceBox,
        detail: '$attendanceCycle일 연속',
        onServer: true,
      );
    }
    return true;
  }

  /// 상자 포인트 2배: 광고를 보면 상자 포인트만큼 한 번 더 준다 (선택).
  /// 상자를 연 날 한 번만. 실제로는 광고 완료 콜백 → 서버 지급.
  bool doubleGift() {
    if (!state.giftToday || state.giftDoubled) return false;
    state = AttendanceState(
      streak: state.streak,
      attendedToday: true,
      giftDoubled: true,
      lastProtectedAt: state.lastProtectedAt,
      protectedToday: state.protectedToday,
    );
    ref
        .read(walletProvider.notifier)
        .earn(
          points: attendanceGiftPoints,
          title: PointTitle.attendanceBox,
          detail: '광고 보고 2배',
        );
    return true;
  }
}

final attendanceProvider =
    NotifierProvider<AttendanceController, AttendanceState>(
      AttendanceController.new,
    );
