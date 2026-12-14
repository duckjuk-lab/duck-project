import 'dart:async';

import 'package:duck_app/app/app.dart';
import 'package:duck_app/app/router.dart';
import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/korean.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/features/redemption/application/catalog.dart';
import 'package:duck_app/features/redemption/application/goal.dart';
import 'package:duck_app/features/review/application/review_prompt.dart';
import 'package:duck_app/features/review/presentation/ask_review.dart';
import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:duck_app/features/rewards/application/roulette.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _now = DateTime(2026, 12, 9, 10);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<Override> overrides = const [],
  String? route,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(() => _now),
        sessionStoreProvider.overrideWithValue(
          MemorySessionStore(
            const SessionState(loggedIn: true, onboarded: true),
          ),
        ),
        ...overrides,
      ],
      child: const DuckApp(),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(DuckApp)),
  );
  if (route != null) {
    unawaited(container.read(routerProvider).push(route));
    await tester.pumpAndSettle();
  }
  return container;
}

ProviderContainer _container() {
  final c = ProviderContainer(
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  addTearDown(c.dispose);
  return c;
}

class _Attended extends AttendanceController {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 5, attendedToday: true);
}

class _Streak14 extends AttendanceController {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 14, attendedToday: true);
}

class _GiftCardGoal extends GoalController {
  @override
  String? build() => 'gift-card-10000';
}

class _Wallet6000 extends WalletController {
  @override
  WalletState build() => super.build().copyWith(points: 6000);
}

const _oddsChanged = RouletteOddsState(changedToday: true);

void main() {
  group('룰렛 확률이 바뀐 날', () {
    testWidgets('룰렛에 표시하고 확률표는 오늘 확률을 보여 준다', (tester) async {
      await _pump(
        tester,
        overrides: [rouletteOddsProvider.overrideWithValue(_oddsChanged)],
        route: AppRoutes.roulette,
      );
      expect(find.text('오늘은 확률이 바뀌었어요 · 바뀐 확률 보기'), findsOneWidget);

      await tester.tap(find.text('오늘은 확률이 바뀌었어요 · 바뀐 확률 보기'));
      await tester.pumpAndSettle();
      expect(find.text('오늘은 확률이 바뀌었어요'), findsOneWidget);
      expect(find.text('68%'), findsOneWidget);
      expect(find.textContaining('평소 확률: 1P 63%'), findsOneWidget);
    });

    testWidgets('평소에는 표시하지 않는다', (tester) async {
      await _pump(tester, route: AppRoutes.roulette);
      expect(find.textContaining('확률이 바뀌었어요'), findsNothing);
    });

    test('바뀐 날에는 낮춘 확률로 뽑는다', () {
      final c = ProviderContainer(
        overrides: [rouletteOddsProvider.overrideWithValue(_oddsChanged)],
      );
      addTearDown(c.dispose);
      expect(c.read(rouletteOddsProvider).odds, rouletteLoweredOdds);
    });
  });

  group('목표 상품 다음 단계', () {
    testWidgets('충전소 미션 하나로 채울 수 있으면 더기가 알려 준다', (tester) async {
      await _pump(
        tester,
        overrides: [
          attendanceProvider.overrideWith(_Attended.new),
          goalProvider.overrideWith(_GiftCardGoal.new),
          walletProvider.overrideWith(_Wallet6000.new),
        ],
      );
      expect(find.text(keepAll('펫보험 견적 하나면 목표까지 바로 모여요')), findsOneWidget);
    });

    testWidgets('목표를 교환하면 다음 목표를 고르자고 한다', (tester) async {
      final c = await _pump(
        tester,
        overrides: [goalProvider.overrideWith(_GiftCardGoal.new)],
      );
      c.read(goalProvider.notifier).exchanged('gift-card-10000');
      await tester.pumpAndSettle();
      expect(find.text('다음 목표를 골라 볼까요?'), findsOneWidget);

      c.read(goalProvider.notifier).set('iced-americano');
      await tester.pumpAndSettle();
      expect(find.text('다음 목표를 골라 볼까요?'), findsNothing);
      expect(c.read(goalReachedProvider), isNull);
    });
  });

  group('인앱 리뷰 요청', () {
    test('물은 뒤 90일, 문의한 날, 발송 전에는 묻지 않는다', () {
      final c = _container();
      final prompt = c.read(reviewPromptProvider.notifier);
      expect(prompt.canAsk(_now), isTrue);

      prompt.asked(_now);
      expect(prompt.canAsk(_now.add(const Duration(days: 89))), isFalse);
      expect(prompt.canAsk(_now.add(const Duration(days: 90))), isTrue);

      final c2 = _container();
      c2.read(reviewPromptProvider.notifier).trouble(_now);
      expect(c2.read(reviewPromptProvider.notifier).canAsk(_now), isFalse);
      expect(
        c2
            .read(reviewPromptProvider.notifier)
            .canAsk(_now.add(const Duration(days: 1))),
        isTrue,
      );

      final c3 = _container();
      c3.read(couponProvider.notifier).exchange(productById('iced-americano'));
      expect(c3.read(reviewPromptProvider.notifier).canAsk(_now), isFalse);
    });

    test('3번 물었으면 더 묻지 않는다', () {
      final c = _container();
      final prompt = c.read(reviewPromptProvider.notifier);
      for (var i = 0; i < reviewMaxAsks; i++) {
        prompt.asked(_now.subtract(Duration(days: 400 - i * 100)));
      }
      expect(prompt.canAsk(_now), isFalse);
    });

    testWidgets('14일 연속 출석 보상을 닫을 때 리뷰 창을 띄운다', (tester) async {
      var asked = 0;
      await _pump(
        tester,
        overrides: [
          attendanceProvider.overrideWith(_Streak14.new),
          storeReviewProvider.overrideWithValue((_) async => asked++),
        ],
        route: AppRoutes.attendanceReward,
      );
      await tester.tap(find.bySemanticsLabel('닫기').first);
      await tester.pumpAndSettle();
      expect(asked, 1);
    });

    testWidgets('단계 업을 닫을 때 한 번 묻고, 다시 열어 닫으면 묻지 않는다', (tester) async {
      var asked = 0;
      final c = await _pump(
        tester,
        overrides: [
          storeReviewProvider.overrideWithValue((_) async => asked++),
        ],
        route: AppRoutes.petStageUp,
      );
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      expect(asked, 1);

      unawaited(c.read(routerProvider).push(AppRoutes.petStageUp));
      await tester.pumpAndSettle();
      await tester.tap(find.text('계속하기'));
      await tester.pumpAndSettle();
      expect(asked, 1);
    });
  });
}
