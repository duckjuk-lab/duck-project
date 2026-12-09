import 'package:duck_app/app/app.dart';
import 'package:duck_app/app/router.dart';
import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/onboarding/application/onboarding.dart';
import 'package:duck_app/features/quiz/application/quiz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 모든 화면이 작은 기기 + 큰 글씨에서도 넘치지 않는지 본다.
final _routes = [
  AppRoutes.login,
  AppRoutes.terms,
  AppRoutes.guardian,
  AppRoutes.petPick,
  AppRoutes.petName,
  AppRoutes.firstPoint,
  AppRoutes.home,
  AppRoutes.benefit,
  AppRoutes.pet,
  AppRoutes.my,
  AppRoutes.attendanceReward,
  AppRoutes.adBonus,
  AppRoutes.quiz(QuizKind.daily),
  AppRoutes.quiz(QuizKind.brand),
  AppRoutes.exchange('iced-americano'),
  AppRoutes.exchange('joint-chewable'),
  AppRoutes.coupon('sample-1'),
  AppRoutes.coupons,
  AppRoutes.points,
  AppRoutes.products,
  AppRoutes.inbox,
  AppRoutes.settings,
  AppRoutes.notificationSettings,
  AppRoutes.notices,
  AppRoutes.termsList,
  AppRoutes.termsDetail(TermsItem.privacy),
];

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
        final router = ProviderScope.containerOf(
          tester.element(find.byType(DuckApp)),
        ).read(routerProvider);

        final failures = <String>[];
        for (final route in _routes) {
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
