import 'package:duck_app/core/notifications/attendance_reminders.dart';
import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final morning = DateTime(2026, 12, 18, 9);

  test('오늘 아직이면 오늘 저녁 8시부터 7일 치', () {
    final plan = planAttendanceReminders(
      now: morning,
      attendance: const AttendanceState(streak: 4, attendedToday: false),
      remind: true,
      protect: true,
    );
    expect(plan, hasLength(attendanceReminderDays));
    expect(plan.first.at, DateTime(2026, 12, 18, 20));
    expect(plan.first.title, '오늘 출석이 아직이에요');
    expect(plan.map((r) => r.id).toSet(), hasLength(plan.length));
  });

  test('오늘 했으면 내일부터, 8시가 지났으면 오늘은 빠진다', () {
    final attended = planAttendanceReminders(
      now: morning,
      attendance: const AttendanceState(streak: 4, attendedToday: true),
      remind: true,
      protect: true,
    );
    expect(attended.first.at, DateTime(2026, 12, 19, 20));
    final late = planAttendanceReminders(
      now: DateTime(2026, 12, 18, 21),
      attendance: const AttendanceState(streak: 4, attendedToday: false),
      remind: true,
      protect: true,
    );
    expect(late.first.at, DateTime(2026, 12, 19, 20));
  });

  test('어제 쉬어 연속을 지킬 수 있으면 오늘은 연속 지키기 문구', () {
    final plan = planAttendanceReminders(
      now: morning,
      attendance: const AttendanceState(
        streak: 0,
        attendedToday: false,
        brokenStreak: 12,
      ),
      remind: false,
      protect: true,
    );
    // 출석 알림은 껐으니 오늘 연속 지키기 한 번만
    expect(plan, hasLength(1));
    expect(plan.single.title, '12일 연속 출석, 아직 지킬 수 있어요');
  });

  test('둘 다 끄면 예약하지 않는다', () {
    expect(
      planAttendanceReminders(
        now: morning,
        attendance: const AttendanceState(streak: 4, attendedToday: false),
        remind: false,
        protect: false,
      ),
      isEmpty,
    );
  });
}
