import 'package:duck_app/app/app.dart';
import 'package:duck_app/app/router.dart';
import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/routes.dart';

/// 모든 화면이 작은 기기 + 큰 글씨에서도 넘치지 않는지 본다.
void main() {
  final sizes = {
    '작은 화면 360x640': const Size(360, 640),
    '시안 390x844': const Size(390, 844),
  };

  for (final size in sizes.entries) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('${size.key}, 글자 $scale배에서 넘치는 화면이 없다', (tester) async {
        tester.view.physicalSize = size.value * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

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
          final error = tester.takeException();
          if (error != null) failures.add('$route: $error');
        }
        expect(failures, isEmpty);
      });
    }
  }
}
