import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Day6 extends AttendanceController {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 6, attendedToday: false);
}

void main() {
  test('출석하면 1P와 먹이 5개, 상자 날이 아니면 2배 없음', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final before = c.read(walletProvider);
    c.read(attendanceProvider.notifier).attend();
    final after = c.read(walletProvider);
    expect(after.points - before.points, attendancePoints);
    expect(after.food - before.food, attendanceFood);
    expect(c.read(attendanceProvider.notifier).doubleGift(), isFalse);
  });

  test('7일째엔 상자 5P, 광고 보면 한 번만 5P 더', () {
    final c = ProviderContainer(
      overrides: [attendanceProvider.overrideWith(_Day6.new)],
    );
    addTearDown(c.dispose);
    final before = c.read(walletProvider).points;
    final attendance = c.read(attendanceProvider.notifier)..attend();
    expect(c.read(attendanceProvider).giftToday, isTrue);
    expect(
      c.read(walletProvider).points - before,
      attendancePoints + attendanceGiftPoints,
    );
    expect(attendance.doubleGift(), isTrue);
    expect(attendance.doubleGift(), isFalse);
    expect(
      c.read(walletProvider).points - before,
      attendancePoints + attendanceGiftPoints * 2,
    );
  });
}
