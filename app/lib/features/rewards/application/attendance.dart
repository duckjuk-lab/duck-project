import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import 'reward_rules.dart';
import 'wallet.dart';
import '../../pet/application/decor_rewards.dart';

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

class AttendanceController extends Notifier<AttendanceState> {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 3, attendedToday: false);

  /// 출석 처리. 이미 했으면 false. 어제 끊겼으면 1일째부터 새로 시작한다.
  /// 서버 연동 시 claim_mission('daily_checkin') 결과로 바꾼다.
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
    final wallet = ref.read(walletProvider.notifier)
      ..earn(
        points: attendancePoints,
        food: attendanceFood,
        title: PointTitle.attendance,
      );
    // 이번 달 출석 날 수 (20일이면 꾸미기 아이템 선물)
    ref.read(monthlyAttendanceProvider.notifier).record();
    if (streak % attendanceCycle == 0) {
      wallet.earn(
        points: attendanceGiftPoints,
        title: PointTitle.attendanceBox,
        detail: '$attendanceCycle일 연속',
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
