import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'wallet.dart';

const attendancePoints = 5;
const attendanceCycle = 7;

class AttendanceState {
  const AttendanceState({required this.streak, required this.attendedToday});

  /// 이어서 출석한 날 수 (오늘 출석했으면 오늘 포함)
  final int streak;
  final bool attendedToday;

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
    state = AttendanceState(streak: state.streak + 1, attendedToday: true);
    ref
        .read(walletProvider.notifier)
        .earn(points: attendancePoints, food: 1, title: '출석체크');
    return true;
  }
}

final attendanceProvider =
    NotifierProvider<AttendanceController, AttendanceState>(
      AttendanceController.new,
    );
