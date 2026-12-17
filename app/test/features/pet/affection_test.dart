import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/pet/application/affection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('레벨과 다음 레벨까지 진행도', () {
    expect((const AffectionState(points: 0)).level, 1);
    const friend = AffectionState(points: 18);
    expect((friend.level, friend.title, friend.toNext), (2, '친구', 12));
    expect(friend.progress, closeTo(8 / 20, 1e-9));
    const max = AffectionState(points: 130);
    expect(
      (max.level, max.maxLevel, max.progress, max.toNext),
      (5, true, 1.0, 0),
    );
  });

  test('하루 5번까지 놀아 줄 수 있고, 날이 바뀌면 다시', () {
    var now = DateTime(2026, 12, 18, 10);
    final container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(() => now)],
    );
    addTearDown(container.dispose);
    final c = container.read(affectionProvider.notifier);

    // 예시: 애정도 18, 오늘 2번
    expect(c.play(), isFalse);
    expect(c.play(), isFalse);
    expect(c.play(), isFalse);
    expect(c.play(), isNull);
    expect(container.read(affectionProvider).points, 21);

    now = DateTime(2026, 12, 19, 9);
    expect(container.read(affectionProvider).playsLeft(now), 5);
    expect(c.play(), isFalse);
  });

  test('레벨이 오르면 알려 준다', () {
    final now = DateTime(2026, 12, 18, 10);
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        affectionProvider.overrideWith(_AlmostBuddy.new),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(affectionProvider.notifier).play(), isTrue);
    expect(container.read(affectionProvider).title, '단짝');
  });
}

class _AlmostBuddy extends AffectionController {
  @override
  AffectionState build() => const AffectionState(points: 29);
}
