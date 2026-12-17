import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:duck_app/features/rewards/data/attendance_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 18, 9);
  AttendanceRecord on(int daysAgo, {int streak = 5}) => AttendanceRecord(
    streak: streak,
    lastDay: DateTime(2026, 12, 18 - daysAgo),
  );

  test('서버 행을 읽는다', () {
    final r = AttendanceRecord.fromRow({
      'streak': 4,
      'last_day': '2026-12-17',
      'last_protected_on': null,
      'month_days': 9,
    });
    expect(r.streak, 4);
    expect(r.lastDay, DateTime(2026, 12, 17));
    expect(r.monthDays, 9);
  });

  test('오늘 했으면 출석함, 어제 했으면 이어진다', () {
    final today = attendanceFromRecord(on(0), now);
    expect((today.attendedToday, today.streak), (true, 5));
    final yesterday = attendanceFromRecord(on(1), now);
    expect((yesterday.attendedToday, yesterday.nextDay), (false, 6));
  });

  test('어제 하루 빠지면 끊긴 연속, 더 빠지면 처음부터', () {
    final missed = attendanceFromRecord(on(2), now);
    expect((missed.streak, missed.brokenStreak), (0, 5));
    expect(missed.canProtect(now), isTrue);
    final gone = attendanceFromRecord(on(3), now);
    expect((gone.streak, gone.brokenStreak, gone.nextDay), (0, 0, 1));
  });

  test('처음 쓰는 사람은 1일째부터', () {
    final first = attendanceFromRecord(const AttendanceRecord(), now);
    expect((first.attendedToday, first.nextDay), (false, 1));
  });
}
