import 'dart:async';

import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:duck_app/features/rewards/data/attendance_repository.dart';
import 'package:duck_app/features/rewards/presentation/mission_box_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final now = DateTime(2026, 12, 18, 9);

  Future<(ProviderContainer, Completer<AttendanceRecord?>)> pump(
    WidgetTester tester,
  ) async {
    final remote = Completer<AttendanceRecord?>();
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        attendanceRepositoryProvider.overrideWithValue(_FakeRepo()),
        remoteAttendanceProvider.overrideWith((ref) => remote.future),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: MissionBoxArrival(child: Scaffold(body: SizedBox())),
        ),
      ),
    );
    return (container, remote);
  }

  testWidgets('앱을 켤 때 서버에서 온 오늘 출석은 상자 도착으로 알리지 않는다', (tester) async {
    final (_, remote) = await pump(tester);
    remote.complete(AttendanceRecord(streak: 4, lastDay: now));
    await tester.pumpAndSettle();
    expect(find.text('출석 상자가 도착했어요'), findsNothing);
  });

  testWidgets('서버 기록을 읽은 뒤 출석하면 상자 도착을 알린다', (tester) async {
    final (container, remote) = await pump(tester);
    remote.complete(
      AttendanceRecord(
        streak: 4,
        lastDay: now.subtract(const Duration(days: 1)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('출석 상자가 도착했어요'), findsNothing);
    container.read(attendanceProvider.notifier).attend();
    await tester.pumpAndSettle();
    expect(find.text('출석 상자가 도착했어요'), findsOneWidget);
  });
}

/// 네트워크 없이 서버 출석이 성공한 척
class _FakeRepo implements AttendanceRepository {
  @override
  Future<AttendanceRecord> fetch() async => const AttendanceRecord();

  @override
  Future<AttendanceRecord> checkIn({bool protect = false}) async =>
      const AttendanceRecord();
}
