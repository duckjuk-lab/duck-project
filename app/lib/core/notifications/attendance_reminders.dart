import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/inbox/application/push_copy.dart';
import '../../features/rewards/application/attendance.dart';
import '../../features/settings/application/notification_prefs.dart';
import '../clock.dart';
import 'local_notifier.dart';

/// 출석 알림 (기획서 2-4 #6 출석 리마인드, #7 스트릭 지키기). 서버 없이 휴대폰이 직접 울린다.
///
/// 개발 제안 (논의 필요):
/// - 저녁 8시에 그날 출석을 안 했으면 울린다. 저녁밥 알림(6시)과 겹치지 않고, 잠들기 전에 한 번 더 들어올 이유.
/// - 오늘은 어제 쉬어서 연속을 지킬 수 있으면 "연속 지키기" 문구로, 아니면 "출석이 아직" 문구로.
/// - 앞으로 7일 치를 예약하고, 앱을 열 때·출석할 때·설정을 바꿀 때 다시 예약한다. 7일 넘게 안 오면 멈춘다.
const attendanceReminderHour = 20;

/// 며칠 치를 미리 예약할지
const attendanceReminderDays = 7;

/// 밥 시간 알림(7000번대)과 겹치지 않는 id 범위
const _idBase = 7100;

/// [now] 부터 [attendanceReminderDays] 일 동안의 출석 알림. 오늘 이미 했거나 지난 시간은 뺀다.
List<LocalReminder> planAttendanceReminders({
  required DateTime now,
  required AttendanceState attendance,
  required bool remind,
  required bool protect,
}) {
  final out = <LocalReminder>[];
  for (var day = 0; day < attendanceReminderDays; day++) {
    if (day == 0 && attendance.attendedToday) continue;
    final at = DateTime(
      now.year,
      now.month,
      now.day + day,
      attendanceReminderHour,
    );
    if (!at.isAfter(now)) continue;
    // 오늘만 끊긴 연속을 알 수 있다
    final canProtect = day == 0 && protect && attendance.canProtect(now);
    if (!canProtect && !remind) continue;
    final text = canProtect
        ? streakPush(attendance.brokenStreak)
        : attendancePush();
    out.add((id: _idBase + day, at: at, title: text.title, body: text.body));
  }
  return out;
}

/// 출석 알림 채널
const attendanceChannel = (
  id: 'attendance',
  name: '출석',
  description: '저녁까지 출석하지 않았으면 알려드려요',
);

abstract class AttendanceReminderScheduler {
  Future<void> replace(List<LocalReminder> reminders);
}

class NoopAttendanceReminders implements AttendanceReminderScheduler {
  @override
  Future<void> replace(List<LocalReminder> reminders) async {}
}

class LocalAttendanceReminders implements AttendanceReminderScheduler {
  @override
  Future<void> replace(List<LocalReminder> reminders) =>
      LocalNotifier.instance.replace(
        channel: attendanceChannel,
        cancelIds: [
          for (var day = 0; day < attendanceReminderDays; day++) _idBase + day,
        ],
        reminders: reminders,
      );
}

final attendanceReminderSchedulerProvider =
    Provider<AttendanceReminderScheduler>((ref) => NoopAttendanceReminders());

/// 알림 설정·오늘 출석이 바뀌면 다시 예약한다. 앱 맨 위에서 지켜본다.
final attendanceReminderSyncProvider = Provider<void>((ref) {
  final prefs = ref.watch(notificationPrefsProvider);
  final attendance = ref.watch(attendanceProvider);
  ref
      .read(attendanceReminderSchedulerProvider)
      .replace(
        planAttendanceReminders(
          now: ref.read(clockProvider)(),
          attendance: attendance,
          remind: prefs.contains(PushKind.attendance),
          protect: prefs.contains(PushKind.streak),
        ),
      );
});
