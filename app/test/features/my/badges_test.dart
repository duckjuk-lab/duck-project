import 'package:duck_app/features/my/application/badges.dart';
import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('기록마다 맞는 배지를 준다', () {
    final met = badgesMet(
      streak: 7,
      attendedToday: true,
      petStage: 3,
      petGrown: false,
      affectionLevel: 2,
      quizSeriesDone: false,
      hasCoupon: true,
    );
    expect(met, {
      AchievementBadge.firstAttend,
      AchievementBadge.week,
      AchievementBadge.growing,
      AchievementBadge.firstGift,
    });
  });

  test('한 번 받은 배지는 기록이 바뀌어도 남는다', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final sub = c.listen(badgesProvider, (_, _) {});
    addTearDown(sub.close);
    final before = c.read(badgesProvider);
    expect(before, isNotEmpty);
    c.invalidate(attendanceProvider);
    expect(c.read(badgesProvider), containsAll(before));
  });
}
