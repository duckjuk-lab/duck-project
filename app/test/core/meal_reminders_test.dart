import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/notifications/meal_reminders.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/settings/application/notification_prefs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Fake implements MealReminderScheduler {
  final calls = <List<MealReminder>>[];
  @override
  Future<void> replace(List<MealReminder> reminders) async =>
      calls.add(reminders);
}

void main() {
  test('켜 둔 끼니만, 지난 시각과 오늘 먹은 끼니는 빼고 7일 치', () {
    final now = DateTime(2026, 12, 20, 9, 30); // 아침 8시는 지났다
    final plan = planMealReminders(
      now: now,
      enabled: {Meal.breakfast, Meal.dinner},
      fedToday: {Meal.dinner},
      petName: '콩떡',
    );
    // 오늘: 아침 지남, 저녁 먹음 → 없음. 내일부터 6일 × 2끼
    expect(plan.length, 12);
    expect(plan.first.at, DateTime(2026, 12, 21, 8));
    expect(plan.first.title, '콩떡이 아침밥을 기다려요');
    expect(plan.map((r) => r.id).toSet().length, plan.length);
    expect(plan.every((r) => r.at.hour >= 8), isTrue);
  });

  test('오늘 아직 안 먹었으면 오늘 저녁도 울린다', () {
    final plan = planMealReminders(
      now: DateTime(2026, 12, 20, 12),
      enabled: {Meal.dinner},
      fedToday: const {},
      petName: '인절미',
    );
    expect(plan.first.at, DateTime(2026, 12, 20, 18));
    expect(plan.first.title, '인절미가 저녁밥을 기다려요');
    expect(plan.length, 7);
  });

  test('밥 시간 알림을 끄면 다시 예약하고, 설정은 저장소에 남는다', () {
    final fake = _Fake();
    final store = MemoryNotificationPrefsStore();
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 20, 6)),
        mealReminderSchedulerProvider.overrideWithValue(fake),
        notificationPrefsStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(mealReminderSyncProvider, (_, _) {});
    addTearDown(sub.close);
    final before = fake.calls.last.length;

    c.read(notificationPrefsProvider.notifier).toggle(PushKind.mealDinner);
    c.read(mealReminderSyncProvider);
    expect(fake.calls.last.length, before - mealReminderDays);
    expect(store.load()!.contains(PushKind.mealDinner), isFalse);
    // 다시 켜도 저장한 설정에서 시작한다
    final c2 = ProviderContainer(
      overrides: [notificationPrefsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c2.dispose);
    expect(
      c2.read(notificationPrefsProvider).contains(PushKind.mealDinner),
      isFalse,
    );
    expect(
      c2.read(notificationPrefsProvider).contains(PushKind.giftArrived),
      isTrue,
    );
  });
}
