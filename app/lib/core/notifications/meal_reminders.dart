import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../features/inbox/application/push_copy.dart';
import '../../features/pet/application/pet.dart';
import '../../features/settings/application/notification_prefs.dart';
import '../clock.dart';

/// 밥 시간 알림 (기획서 2-4 #4, 3-5). 서버 없이 휴대폰이 직접 울린다.
///
/// 개발 제안 (논의 필요):
/// - 아침은 8시, 점심 11시, 저녁 6시에 울린다. 아침밥 시간은 7시부터지만 "아침 8시 전에는 안 보낸다"(2-4)를 지킨다.
/// - 앞으로 7일 치를 한 번씩 예약하고, 앱을 열 때·먹이를 줄 때·설정을 바꿀 때 다시 예약한다.
///   이미 먹은 끼니는 오늘 알림을 빼고, 7일 넘게 안 오면 알림도 멈춘다(휴면 알림은 따로).
/// - 하루 3번 한도는 밥 시간 알림만으로 다 쓸 수 있다. 서버 푸시가 붙으면 그때 함께 센다.
const mealReminderHour = {Meal.breakfast: 8, Meal.lunch: 11, Meal.dinner: 18};

/// 며칠 치를 미리 예약할지
const mealReminderDays = 7;

/// 예약할 알림 한 개
typedef MealReminder = ({
  int id,
  DateTime at,
  Meal meal,
  String title,
  String body,
});

/// [now] 부터 [mealReminderDays] 일 동안 켜 둔 끼니 알림. 이미 지났거나 오늘 먹은 끼니는 뺀다.
List<MealReminder> planMealReminders({
  required DateTime now,
  required Set<Meal> enabled,
  required Set<Meal> fedToday,
  required String petName,
}) {
  final out = <MealReminder>[];
  for (var day = 0; day < mealReminderDays; day++) {
    for (final meal in Meal.values) {
      if (!enabled.contains(meal)) continue;
      if (day == 0 && fedToday.contains(meal)) continue;
      final at = DateTime(
        now.year,
        now.month,
        now.day + day,
        mealReminderHour[meal]!,
      );
      if (!at.isAfter(now)) continue;
      final text = mealTimePush(petName, meal.label);
      out.add((
        id: _idBase + meal.index * 10 + day,
        at: at,
        meal: meal,
        title: text.title,
        body: text.body,
      ));
    }
  }
  return out;
}

/// 다른 알림과 겹치지 않는 id 범위
const _idBase = 7000;

/// 알림을 실제로 예약하는 곳. 테스트·웹·둘러보기에서는 아무것도 안 한다.
abstract class MealReminderScheduler {
  Future<void> replace(List<MealReminder> reminders);
}

class NoopMealReminders implements MealReminderScheduler {
  @override
  Future<void> replace(List<MealReminder> reminders) async {}
}

class LocalMealReminders implements MealReminderScheduler {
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

  @override
  Future<void> replace(List<MealReminder> reminders) async {
    try {
      await _init();
      for (final meal in Meal.values) {
        for (var day = 0; day < mealReminderDays; day++) {
          await _plugin.cancel(id: _idBase + meal.index * 10 + day);
        }
      }
      for (final r in reminders) {
        await _plugin.zonedSchedule(
          id: r.id,
          title: r.title,
          body: r.body,
          scheduledDate: tz.TZDateTime.from(r.at, tz.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'meal_time',
              '밥 시간',
              channelDescription: '펫 밥 시간에 아직 안 먹었으면 알려드려요',
              importance: Importance.defaultImportance,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('[meal] 밥 시간 알림을 예약하지 못했어요: $e');
    }
  }
}

final mealReminderSchedulerProvider = Provider<MealReminderScheduler>(
  (ref) => NoopMealReminders(),
);

/// 켜 둔 끼니·오늘 먹은 끼니·펫 이름이 바뀌면 다시 예약한다. 앱 맨 위에서 지켜본다.
final mealReminderSyncProvider = Provider<void>((ref) {
  final prefs = ref.watch(notificationPrefsProvider);
  final pet = ref.watch(petProvider);
  final now = ref.read(clockProvider)();
  final enabled = {
    if (prefs.contains(PushKind.mealBreakfast)) Meal.breakfast,
    if (prefs.contains(PushKind.mealLunch)) Meal.lunch,
    if (prefs.contains(PushKind.mealDinner)) Meal.dinner,
  };
  final last = pet.lastFedAt;
  final fed =
      last.year == now.year && last.month == now.month && last.day == now.day
      ? pet.mealsToday
      : const <Meal>{};
  ref
      .read(mealReminderSchedulerProvider)
      .replace(
        planMealReminders(
          now: now,
          enabled: enabled,
          fedToday: fed,
          petName: pet.name,
        ),
      );
});
