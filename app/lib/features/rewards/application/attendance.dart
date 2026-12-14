import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reward_rules.dart';
import 'wallet.dart';

export 'reward_rules.dart';

class AttendanceState {
  const AttendanceState({
    required this.streak,
    required this.attendedToday,
    this.giftDoubled = false,
  });

  /// 이어서 출석한 날 수 (오늘 출석했으면 오늘 포함)
  final int streak;
  final bool attendedToday;

  /// 오늘 상자 포인트를 광고 보고 2배로 받았는지
  final bool giftDoubled;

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

  /// 출석 처리. 이미 했으면 false.
  /// 서버 연동 시 claim_mission('daily_checkin') 결과로 바꾼다.
  bool attend() {
    if (state.attendedToday) return false;
    final streak = state.streak + 1;
    state = AttendanceState(streak: streak, attendedToday: true);
    final wallet = ref.read(walletProvider.notifier)
      ..earn(
        points: attendancePoints,
        food: attendanceFood,
        title: PointTitle.attendance,
      );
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
