import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 휴대폰이 직접 울리는 알림 한 개
typedef LocalReminder = ({int id, DateTime at, String title, String body});

/// 알림 채널 (안드로이드 설정에서 사람이 보는 이름)
typedef ReminderChannel = ({String id, String name, String description});

/// 서버 없이 휴대폰이 예약해서 울리는 알림 (밥 시간, 출석). 한국 시간 기준.
class LocalNotifier {
  LocalNotifier._();

  static final instance = LocalNotifier._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// [cancelIds] 를 모두 지우고 [reminders] 를 새로 예약한다
  Future<void> replace({
    required ReminderChannel channel,
    required Iterable<int> cancelIds,
    required List<LocalReminder> reminders,
  }) async {
    try {
      await _init();
      for (final id in cancelIds) {
        await _plugin.cancel(id: id);
      }
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: r.title,
          body: r.body,
          scheduledDate: tz.TZDateTime.from(r.at, tz.local),
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              channel.id,
              channel.name,
              channelDescription: channel.description,
              importance: Importance.defaultImportance,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('[notify] ${channel.name} 알림을 예약하지 못했어요: $e');
    }
  }
}
