import 'dart:async';

import 'package:duck_app/app/app.dart';
import 'package:duck_app/app/router.dart';
import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/korean.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/features/benefit/application/offerwall.dart';
import 'package:duck_app/features/redemption/application/catalog.dart';
import 'package:duck_app/features/redemption/application/goal.dart';
import 'package:duck_app/features/review/application/review_prompt.dart';
import 'package:duck_app/features/review/presentation/ask_review.dart';
import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:duck_app/features/rewards/application/roulette.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:duck_app/features/settings/presentation/notices_screen.dart';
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

class _Wallet1000 extends WalletController {
  @override
  WalletState build() => super.build().copyWith(points: 1000);
}

/// 4,200P 보다 큰 미션은 이미 참여했다
class _BigOffersJoined extends OfferwallController {
  @override
  OfferwallState build() => OfferwallState(
    participations: [
      for (final o in sampleOffers)
        if (o.points > 4200)
          OfferParticipation(
            offer: o,
            status: OfferStatus.pending,
            at: DateTime(2026, 12, 9),
          ),
    ],
  );
}

class _Wallet6000 extends WalletController {
  @override
  WalletState build() => super.build().copyWith(points: 6000);
}

final _oddsUpcoming = RouletteOddsState(
  upcoming: RouletteOddsChange(
    from: DateTime(2026, 12, 20),
    odds: const [
      (points: 1, percent: 60),
      (points: 2, percent: 27),
      (points: 3, percent: 9),
      (points: 5, percent: 3),
      (points: rouletteJackpot, percent: 1),
    ],
  ),
);

void main() {
  group('룰렛 확률은 고정이고 바꿀 때는 미리 알린다 (확정안 3-11)', () {
    testWidgets('평소에는 룰렛·확률표에 바뀐다는 표시가 없다', (tester) async {
      await _pump(tester, route: AppRoutes.roulette);
      expect(find.textContaining('확률이 바뀌'), findsNothing);

      await _pump(tester, route: AppRoutes.rewardOdds);
      expect(find.textContaining('확률이 바뀌'), findsNothing);
      expect(find.text('63%'), findsOneWidget);
      expect(find.textContaining('평소 확률'), findsNothing);
    });

    testWidgets('변경이 예약되면 확률표에 날짜와 바뀐 뒤 확률을 한 줄로 보인다', (tester) async {
      await _pump(
        tester,
        overrides: [rouletteOddsProvider.overrideWithValue(_oddsUpcoming)],
        route: AppRoutes.rewardOdds,
      );
      expect(find.text('12월 20일부터 확률이 바뀌어요'), findsOneWidget);
      expect(find.textContaining('바뀐 뒤: 1P 60%'), findsOneWidget);
      // 지금 확률은 그대로
      expect(find.text('63%'), findsOneWidget);
    });

    test('예약이 있어도 지금은 고정 확률로 뽑는다', () {
      final c = ProviderContainer(
        overrides: [rouletteOddsProvider.overrideWithValue(_oddsUpcoming)],
      );
      addTearDown(c.dispose);
      expect(c.read(rouletteOddsProvider).odds, rouletteOdds);
    });

    testWidgets('공지에 종류가 보인다', (tester) async {
      await _pump(
        tester,
        overrides: [
          noticesProvider.overrideWith(
            (ref) => [
              Notice(
                NoticeKind.oddsChange,
                '룰렛 확률이 바뀌어요',
                DateTime(2026, 12, 17),
                '12월 20일부터 확률이 바뀌어요.',
              ),
            ],
          ),
        ],
        route: AppRoutes.notices,
      );
      expect(find.text('확률 변경 · 2026.12.17'), findsOneWidget);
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

    testWidgets('미션 하나로 못 채우면 가장 큰 미션으로 목표의 몇 %가 모이는지 알려 준다', (tester) async {
      await _pump(
        tester,
        overrides: [
          attendanceProvider.overrideWith(_Attended.new),
          goalProvider.overrideWith(_GiftCardGoal.new),
          walletProvider.overrideWith(_Wallet1000.new),
          offerwallProvider.overrideWith(_BigOffersJoined.new),
        ],
      );
      // 1,000P + 펫보험 4,200P = 10,000P 상품의 52%
      expect(find.text(keepAll('펫보험 견적 하면 목표의 52%가 모여요')), findsOneWidget);
      expect(goalPercentAfter(points: 9990, earn: 0, price: 10000), 99);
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
