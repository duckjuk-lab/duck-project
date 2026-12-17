import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/pet/application/decor.dart';
import 'package:duck_app/features/pet/application/decor_rewards.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  ProviderContainer make() {
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        decorStoreProvider.overrideWithValue(
          MemoryDecorStore(const DecorState()),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('오늘 상자를 7일 연속 열면 아이템 선물, 하루 빠지면 다시 1일', () {
    now = DateTime(2026, 12, 1, 20);
    final c = make();
    final s = c.read(todayBoxStreakProvider.notifier);
    DecorItem? gift;
    for (var d = 0; d < 7; d++) {
      now = DateTime(2026, 12, 1 + d, 20);
      gift = s.record();
    }
    expect(c.read(todayBoxStreakProvider).days, 7);
    expect(gift, DecorItem.boneToy);
    expect(c.read(decorProvider).owned, {DecorItem.boneToy});
    // 같은 날 두 번은 세지 않는다
    expect(s.record(), isNull);
    expect(c.read(todayBoxStreakProvider).days, 7);
    // 하루 빠지면 처음부터
    now = DateTime(2026, 12, 9, 20);
    s.record();
    expect(c.read(todayBoxStreakProvider).days, 1);
  });

  test('이번 달 20일째 출석하면 한 번 선물, 다음 달은 새로 센다', () {
    now = DateTime(2026, 12, 25);
    final c = make();
    final m = c.read(monthlyAttendanceProvider.notifier); // 예시: 12일
    DecorItem? gift;
    for (var i = 0; i < 8; i++) {
      gift = m.record();
    }
    expect(c.read(monthlyAttendanceProvider).days, 20);
    expect(gift, isNotNull);
    expect(m.record(), isNull, reason: '21일째는 선물 없음');
    now = DateTime(2027, 1, 2);
    m.record();
    expect(c.read(monthlyAttendanceProvider).days, 1);
    expect(c.read(monthlyAttendanceProvider).gift, isNull);
  });
}
