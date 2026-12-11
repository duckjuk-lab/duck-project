import 'package:duck_app/app/app.dart';
import 'package:duck_app/app/router.dart';
import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/routes.dart';

/// 모든 화면이 접근성 기본 기준을 지키는지 본다.
/// - 누를 수 있는 곳은 48x48dp 이상 (Android 기준)
/// - 누를 수 있는 곳은 화면 낭독기가 읽을 이름이 있다
/// - 글자와 배경의 명암비가 충분하다
void main() {
  final guidelines = {
    '터치 영역 48dp': androidTapTargetGuideline,
    '버튼 이름': labeledTapTargetGuideline,
    '글자 명암비': textContrastGuideline,
  };

  for (final g in guidelines.entries) {
    testWidgets('모든 화면이 ${g.key} 기준을 지킨다', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => DateTime(2026, 12, 9, 10)),
          ],
          child: const DuckApp(),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DuckApp)),
      );
      final router = container.read(routerProvider);

      final failures = <String>[];
      for (final route in allRoutes) {
        container.read(sessionProvider.notifier).debugSet(sessionFor(route));
        router.go(route);
        await tester.pumpAndSettle();
        final result = await g.value.evaluate(tester);
        if (!result.passed) failures.add('[$route]\n${result.reason}');
      }
      semantics.dispose();
      expect(failures, isEmpty, reason: failures.join('\n\n'));
    });
  }
}
