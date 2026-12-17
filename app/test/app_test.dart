import 'dart:async';

import 'package:duck_app/app/app.dart';
import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/notifications/notification_permission.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/features/rewards/application/attendance.dart';
import 'package:duck_app/app/router.dart';
import 'package:duck_app/features/inbox/application/inbox.dart';
import 'package:duck_app/features/onboarding/application/onboarding.dart';
import 'package:duck_app/features/onboarding/application/real_pet.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/pet/application/pet_lines.dart';
import 'package:duck_app/core/design/tokens.dart';
import 'package:duck_app/features/quiz/application/quiz.dart';
import 'package:duck_app/features/redemption/application/goal.dart';
import 'package:duck_app/features/today/application/today_tasks.dart';
import 'package:duck_app/features/settings/application/notification_prefs.dart';
import 'package:duck_app/features/rewards/application/ads.dart';
import 'package:duck_app/features/support/data/inquiry_repository.dart';
import 'package:duck_app/features/rewards/application/mission_box.dart';
import 'package:duck_app/features/rewards/application/rewarded_ad.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:duck_app/core/design/widgets.dart';
import 'package:duck_app/features/pet/presentation/decor_shop_screen.dart';

final _now = DateTime(2026, 12, 9, 10);

/// 먹이 1개만 더 주면 다 자라는 펫
class _AlmostGrown extends PetController {
  @override
  PetState build() => super.build().copyWith(totalFed: petGrowFood - 1);
}

/// 먹이 1개만 더 주면 다음 단계(청소년)가 되는 펫
class _AlmostNextStage extends PetController {
  @override
  PetState build() => super.build().copyWith(totalFed: foodPerStage * 3 - 1);
}

/// 사흘 동안 안 온 사용자의 펫 ("기다렸어요")
class _LongAway extends PetController {
  @override
  PetState build() =>
      super.build().copyWith(lastFedAt: _now.subtract(const Duration(days: 3)));
}

/// 어제 하루 쉬어서 12일 연속이 끊긴 사용자
class _MissedYesterday extends AttendanceController {
  @override
  AttendanceState build() =>
      const AttendanceState(streak: 0, attendedToday: false, brokenStreak: 12);
}

/// 사흘 전에 이미 연속을 지킨 사용자
class _ProtectedRecently extends AttendanceController {
  @override
  AttendanceState build() => AttendanceState(
    streak: 0,
    attendedToday: false,
    brokenStreak: 12,
    lastProtectedAt: _now.subtract(const Duration(days: 3)),
  );
}

/// 서버에 문의를 못 남기는 경우
class _FailingInquiries implements InquiryRepository {
  @override
  Future<void> send({required String kind, required String body}) =>
      Future.error(Exception('network'));
}

/// 오늘 광고를 다 본 사용자
class _AdReady extends AdController {
  @override
  AdState build() => const AdState(watchedToday: 3, nextAvailableAt: null);
}

class _AdDone extends AdController {
  @override
  AdState build() =>
      const AdState(watchedToday: adDailyLimit, nextAvailableAt: null);
}

/// 포인트가 1,000P 뿐인 지갑
class _LowWallet extends WalletController {
  @override
  WalletState build() => super.build().copyWith(points: 1000);
}

class _MidWallet extends WalletController {
  @override
  WalletState build() => super.build().copyWith(points: 5000);
}

/// 온보딩까지 마친 사용자
const _onboarded = SessionState(loggedIn: true, onboarded: true);

Future<void> _pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  SessionState session = _onboarded,
  SessionStore? store,
  DateTime? now,
}) async {
  // 시안 기준 화면 (390 x 844)
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(() => now ?? _now),
        sessionStoreProvider.overrideWithValue(
          store ?? MemorySessionStore(session),
        ),
        ...overrides,
      ],
      child: const DuckApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('온보딩을 마치면 고른 펫의 고정 이름으로 홈이 열린다', (tester) async {
    final store = MemorySessionStore();
    await _pumpApp(tester, store: store);

    expect(find.text('덕분에'), findsOneWidget);
    await _tap(tester, '카카오 로그인');

    // 필수 동의 전에는 다음으로 갈 수 없다
    await _tap(tester, '다음');
    expect(find.text('필수 항목 모두 동의'), findsOneWidget);
    await _tap(tester, '필수 항목 모두 동의');
    await _tap(tester, '다음');
    expect(find.text('필수 항목 모두 동의'), findsOneWidget);

    // 만 14세 확인은 출생연도로 한다. 만 14세 미만일 수 있으면 막는다
    await _tap(tester, '출생연도 고르기 (만 14세 이상)');
    await _tap(tester, '2012년');
    expect(find.text('만 14세부터 가입할 수 있어요'), findsOneWidget);
    await _tap(tester, '2012년생');
    await _tap(tester, '2008년');
    expect(find.text('만 14세부터 가입할 수 있어요'), findsNothing);
    await _tap(tester, '다음');

    expect(find.text('1 / 3'), findsOneWidget);
    await _tap(tester, '고양이랑 살아요');
    // 함께 사는 아이 이름은 선택이다
    expect(find.text('우리 아이 이름 (선택)'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '  나비 ');
    await _tap(tester, '다음');

    // 이름은 짓지 않고 펫마다 정해진 이름을 쓴다
    expect(find.text('2 / 3'), findsOneWidget);
    await _tap(tester, '고양이');
    await _tap(tester, '다음');

    // 펫을 고르면 바로 첫 먹이를 직접 줘 본다
    final name = PetSpecies.cat.petName;
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('$name에게\n첫 먹이를 줘 볼까요?'), findsOneWidget);
    await _tap(tester, '먹이 주기');
    expect(find.bySemanticsLabel('냠냠! 고마워요'), findsOneWidget);
    await _tap(tester, '다음');

    expect(find.text('$name를 만났어요\n1P를 드릴게요'), findsOneWidget);
    await _tap(tester, '시작하기');

    // 마지막으로 알림 허용을 묻는다. 거절해도 온보딩은 끝난다
    expect(find.text('밥 시간에\n알려 드릴까요?'), findsOneWidget);
    expect(store.load(), isNot(_onboarded));
    await _tap(tester, '나중에 할게요');

    expect(find.text(name), findsWidgets);
    expect(find.text('12,480P'), findsOneWidget);
    // 온보딩을 마친 기록이 저장된다
    expect(store.load(), _onboarded);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    final realPet = container.read(realPetProvider);
    expect((realPet?.kind, realPet?.name), (Guardian.cat, '나비'));
  });

  testWidgets('온보딩에는 건너뛰기가 없고, 뒤로는 이전 단계로 간다', (tester) async {
    await _pumpApp(tester, session: const SessionState());
    await _tap(tester, '카카오 로그인');
    await _tap(tester, '필수 항목 모두 동의');
    await _tap(tester, '출생연도 고르기 (만 14세 이상)');
    await _tap(tester, '2008년');
    await _tap(tester, '다음');

    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.bySemanticsLabel('건너뛰기'), findsNothing);
    await tester.tap(find.bySemanticsLabel('뒤로'));
    await tester.pumpAndSettle();
    expect(find.text('필수 항목 모두 동의'), findsOneWidget);
  });

  testWidgets('온보딩을 마친 사용자는 앱을 열면 바로 홈이다', (tester) async {
    await _pumpApp(tester);
    expect(find.text('배고파요…'), findsOneWidget);
    expect(find.text('카카오 로그인'), findsNothing);
  });

  testWidgets('로그인 화면은 소개 3장을 옆으로 넘겨 본다', (tester) async {
    await _pumpApp(tester, session: const SessionState());
    expect(find.text('펫을 키워요'), findsOneWidget);
    await tester.drag(find.text('펫을 키워요'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('먹이 2,000개면 기프티콘'), findsOneWidget);
  });

  testWidgets('로그인만 하고 온보딩을 안 마쳤으면 온보딩부터 이어서 한다', (tester) async {
    await _pumpApp(tester, session: const SessionState(loggedIn: true));
    expect(find.text('필수 항목 모두 동의'), findsOneWidget);
  });

  testWidgets('로그아웃 후 다시 로그인하면 온보딩 없이 홈으로 간다', (tester) async {
    final store = MemorySessionStore(_onboarded);
    await _pumpApp(tester, store: store);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );

    await container.read(sessionProvider.notifier).logOut();
    await tester.pumpAndSettle();
    expect(find.text('카카오 로그인'), findsOneWidget);
    expect(store.load(), const SessionState(onboarded: true));

    await _tap(tester, '카카오 로그인');
    expect(find.text('배고파요…'), findsOneWidget);
    expect(find.text('필수 항목 모두 동의'), findsNothing);
  });

  testWidgets('홈에서 출석하면 1P와 먹이 5개를 받는다', (tester) async {
    await _pumpApp(tester);

    expect(find.text('배고파요…'), findsOneWidget);
    await _tap(tester, '출석하기');

    expect(find.text('4일째 출석했어요'), findsOneWidget);
    expect(find.text('사흘만 더 오면 선물 상자를 열 수 있어요'), findsOneWidget);
    // 이번 달 출석: 예시 12일 + 오늘
    expect(find.text('13 / 20일'), findsOneWidget);
    // 펫이 함께 기뻐한다
    expect(find.bySemanticsLabel('콩떡이 기뻐해요'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('닫기'));
    await tester.pumpAndSettle();
    // 출석 보상 화면을 닫으면 미션 상자가 도착한다
    expect(find.text('출석 상자가 도착했어요'), findsOneWidget);
    await _tap(tester, '나중에 열기');
    expect(find.text('12,481P'), findsOneWidget);
    expect(find.text('4일째 출석했어요'), findsOneWidget);

    // 먹이 수는 펫 탭에서만 보인다
    await tester.tap(find.bySemanticsLabel('펫'));
    await tester.pumpAndSettle();
    expect(find.text('17개 남음'), findsOneWidget);
  });

  testWidgets('홈 펫 카드는 밥 시간 밖에 다음 밥 시간까지 남은 시간을 보인다', (tester) async {
    await _pumpApp(tester);
    // 오전 10시: 아침밥 시간이 끝났고 점심은 11시부터
    expect(find.text('점심까지 1시간'), findsOneWidget);
    // 제휴 광고 카드는 홈에 없다 (확정안 #9)
    expect(find.textContaining('제휴 광고'), findsNothing);
  });

  testWidgets('마지막 먹이를 주면 다 자란 축하 화면이 뜬다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [petProvider.overrideWith(_AlmostGrown.new)],
    );

    await _tap(tester, '먹이 주기');
    expect(find.text('1,500원 기프티콘'), findsOneWidget);
    expect(find.text('3영업일 안에 기프티콘함으로 보내 드려요'), findsOneWidget);
  });

  testWidgets('퀴즈를 맞히면 포인트가 쌓이고, 포인트로 상품을 교환한다', (tester) async {
    await _pumpApp(tester);

    await _tap(tester, '오늘의 퀴즈');
    await _tap(tester, '한국은행');
    expect(find.text('정답이에요, 1P와 먹이 5개!'), findsOneWidget);
    await _tap(tester, '다음에 할게요');
    await _tap(tester, '나중에 열기');
    expect(find.text('12,481P'), findsOneWidget);

    await _tap(tester, '아이스 아메리카노 T');
    expect(find.text('7,781P'), findsOneWidget);
    await _tap(tester, '본인인증하고 교환하기');
    // 확인 시트에서 한 번 더 누른다
    expect(find.text('포인트는 바로 빠지고, 3영업일 안에 기프티콘함으로 보내 드려요.'), findsOneWidget);
    // 화면 제목에도 '교환하기' 가 있어 시트 버튼(마지막)을 누른다
    await tester.tap(find.text('교환하기').last);
    await tester.pumpAndSettle();

    // 바로 바코드가 아니라 기프티콘함 맨 위에 "발송 준비 중" (3영업일, 주말 빼고)
    expect(find.text('기프티콘함'), findsOneWidget);
    expect(find.text('발송 준비 중'), findsOneWidget);
    expect(find.text('12월 14일까지 보내 드려요. 오면 알림으로 알려 드릴게요.'), findsOneWidget);
    expect(find.text('7,781P'), findsNothing);
  });

  testWidgets('MY 우리 아이들 카드에서 우리 아이 이름을 고친다', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, 'MY');
    await tester.scrollUntilVisible(find.text('보리'), 200);
    expect(find.text('생일을 알려 주시면 챙겨 드려요'), findsOneWidget);
    await _tap(tester, '보리');
    expect(find.text('사진은 이 휴대폰에만 저장해요'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '  콩이 ');
    await _tap(tester, '저장하기');
    await tester.scrollUntilVisible(find.text('콩이'), 200);
    expect(find.text('콩이'), findsOneWidget);
  });

  testWidgets('MY 에서 포인트 내역과 기프티콘함을 연다', (tester) async {
    await _pumpApp(tester);

    await _tap(tester, '출석하기');
    await tester.tap(find.bySemanticsLabel('닫기'));
    await tester.pumpAndSettle();
    await _tap(tester, '나중에 열기');

    await tester.tap(find.bySemanticsLabel('MY'));
    await tester.pumpAndSettle();
    await _tap(tester, '포인트 내역');
    // 항목 이름은 하나로 통일하고, 무엇인지는 시간 옆에 작게
    expect(find.text('출석'), findsWidgets);
    expect(find.text('+1P'), findsWidgets);
    // 곧 사라질 포인트는 맨 위에 고정, 바로 바꾸러 갈 수 있다
    expect(find.text('320P가 1월 31일에 사라져요'), findsOneWidget);
    expect(find.text('소멸 전에 바꾸기'), findsOneWidget);
    await _tap(tester, '사용');
    expect(find.text('교환'), findsOneWidget);
    expect(find.textContaining('카페 라떼 T'), findsOneWidget);
    expect(find.text('출석'), findsNothing);

    await tester.tap(find.bySemanticsLabel('뒤로'));
    await tester.pumpAndSettle();
    // 곧 만료되는 기프티콘이 있으면 MY 에서 바로 보인다
    expect(find.text('곧 만료 1개'), findsOneWidget);
    await _tap(tester, '기프티콘함');
    expect(find.text('사용 가능 3'), findsOneWidget);
    // 펫을 다 키워서 받은 기프티콘은 펫 이름을 붙여 보여 준다
    expect(find.text('콩떡이 준 선물'), findsOneWidget);
    // 곧 만료되는 기프티콘이 맨 위에 배지와 함께
    expect(find.text('D-3'), findsOneWidget);
    await _tap(tester, '사용 완료');
    expect(find.text('다 쓴 기프티콘이 없어요'), findsOneWidget);
    // 기간이 지난 기프티콘은 따로 모아 둔다
    await _tap(tester, '만료');
    expect(find.textContaining('만료됐어요'), findsOneWidget);
  });

  testWidgets('충전소 미션을 찜해 두고 찜한 것만 모아 본다', (tester) async {
    await _pumpApp(tester);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    ).read(routerProvider);
    unawaited(router.push(AppRoutes.pointStation));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('펫보험 무료 견적 받기'));
    await tester.pumpAndSettle();
    await _tap(tester, '펫보험 무료 견적 받기');
    await _tap(tester, '나중에 하기 (찜)');
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('찜'), findsOneWidget);
    await tester.ensureVisible(find.text('찜 1'));
    await tester.pumpAndSettle();
    await _tap(tester, '찜 1');
    expect(find.text('미션 1개'), findsOneWidget);
  });

  testWidgets('광고 보너스를 받으면 오늘 할 일 진행도도 보인다', (tester) async {
    await _pumpApp(tester);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    ).read(routerProvider);
    unawaited(router.push(AppRoutes.adBonus));
    await tester.pumpAndSettle();
    expect(find.text('오늘 할 일'), findsOneWidget);
    expect(find.textContaining('다음은 '), findsOneWidget);
  });

  testWidgets('MY 배지 진열장에서 받은 배지와 아직인 배지를 본다', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, 'MY');
    await tester.scrollUntilVisible(find.text('배지 진열장'), 200);
    await _tap(tester, '배지 진열장');
    expect(find.textContaining('배지 '), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('^첫 기프티콘, 받았어요')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^한 달 개근, 아직')), findsOneWidget);
  });

  testWidgets('MY 도감은 종마다 만난 친구를 보여 준다', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, 'MY');
    await _tap(tester, '도감');
    expect(find.text('아직 졸업한 친구가 없어요'), findsOneWidget);
    expect(find.bySemanticsLabel('강아지, 키우는 중'), findsOneWidget);
    expect(find.bySemanticsLabel('고양이, 아직 못 만났어요'), findsOneWidget);
  });

  testWidgets('펫 선물 기프티콘과 첫 기프티콘 인증샷', (tester) async {
    await _pumpApp(tester);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    ).read(routerProvider);
    unawaited(router.push(AppRoutes.coupon('sample-pet-gift')));
    await tester.pumpAndSettle();
    expect(find.text('다 자란 콩떡이 고마운 마음을 담아 보냈어요'), findsOneWidget);
    // 처음 받은 기프티콘이 아니면 인증샷은 없다
    expect(find.text('첫 기프티콘 인증샷 공유하기'), findsNothing);

    unawaited(router.push(AppRoutes.coupon('sample-expired')));
    await tester.pumpAndSettle();
    await _tap(tester, '첫 기프티콘 인증샷 공유하기');
    expect(find.text('덕분에로 받은 첫 기프티콘!'), findsOneWidget);
    expect(find.text('바코드는 담기지 않아요'), findsOneWidget);
  });

  testWidgets('꾸미기 조각으로 아이템을 사면 펫 방에 놓인다', (tester) async {
    await _pumpApp(tester);
    final router = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    ).read(routerProvider);
    unawaited(router.push(AppRoutes.decor));
    await tester.pumpAndSettle();
    expect(find.text('가진 꾸미기 조각 4개'), findsOneWidget);
    await tester.ensureVisible(find.text('뼈다귀 장난감'));
    await tester.pumpAndSettle();
    final row = find.ancestor(
      of: find.text('뼈다귀 장난감'),
      matching: find.byType(DecorRow),
    );
    await tester.tap(find.descendant(of: row, matching: find.text('사기')));
    await tester.pumpAndSettle();
    await _tap(tester, '조각 2개로 사기');
    expect(find.text('가진 꾸미기 조각 2개'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('뒤로'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('펫'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('뼈다귀 장난감'), findsOneWidget);
  });

  testWidgets('펫 탭 걸음 보상 버튼은 걸음 보상 칸으로 내려간다', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('펫'));
    await tester.pumpAndSettle();
    final heading = find.text('걸음 보상').last;
    expect(tester.getTopLeft(heading).dy, greaterThan(844));
    await tester.tap(find.text('걸음 보상').first);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(heading).dy, lessThan(844 / 2));
  });

  testWidgets('먹이가 없으면 모으는 방법을 알려준다', (tester) async {
    await _pumpApp(tester);

    // 먹이 12개를 다 쓴다
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.text('먹이 주기'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();

    await tester.tap(find.text('먹이 주기'));
    await tester.pumpAndSettle();
    expect(find.text('먹이가 다 떨어졌어요'), findsOneWidget);
    // 먹이 모으기 시트에는 광고 줄이 없다 (확정안 #9)
    expect(find.text('먹이 $adFood개 + 포인트'), findsNothing);
    expect(find.text('먹이 $attendanceFood개'), findsOneWidget);
  });

  testWidgets('먹이 주기를 길게 누르면 손을 뗄 때까지 연속으로 준다', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('펫'));
    await tester.pumpAndSettle();
    expect(find.text('12개 남음'), findsOneWidget);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('먹이 주기')),
    );
    // 길게 누른 순간 1개, 그 뒤 간격마다 1개씩
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 10));
    await tester.pump(AppDuration.feedHold * 3);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('8개 남음'), findsOneWidget);
  });

  testWidgets('더기 말풍선은 지금 할 일로 이어진다', (tester) async {
    await _pumpApp(tester);

    // 출석 전: 말풍선을 누르면 바로 출석
    expect(find.bySemanticsLabel('출석하면 먹이 5개, 오늘도 와 줘서 고마워요'), findsOneWidget);
    await tester.tap(find.byType(MascotBubble).first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('닫기'));
    await tester.pumpAndSettle();
    await _tap(tester, '나중에 열기');

    // 예시 상태는 다음 광고까지 4분 12초: 기다리는 동안 퀴즈로
    expect(find.bySemanticsLabel('5분 뒤 간식이 와요. 그동안 퀴즈 하나!'), findsOneWidget);
    await tester.tap(find.byType(MascotBubble).first);
    await tester.pumpAndSettle();
    expect(find.text('우리나라 기준금리를\n정하는 곳은?'), findsOneWidget);
  });

  testWidgets('먹이로 성장 단계가 오르면 축하 화면이 뜬다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [petProvider.overrideWith(_AlmostNextStage.new)],
    );

    await _tap(tester, '먹이 주기');
    expect(find.bySemanticsLabel('콩떡이 청소년이 됐어요!'), findsOneWidget);
    expect(find.text('사진 공유하기'), findsOneWidget);
    await _tap(tester, '계속하기');
    expect(find.text('사진 공유하기'), findsNothing);
  });

  testWidgets('퀴즈를 틀려도 정답 보기를 고르면 정답과 해설을 보여 준다', (tester) async {
    await _pumpApp(tester);

    await _tap(tester, '오늘의 퀴즈');
    await _tap(tester, '기획재정부');
    expect(find.text('아쉽게 틀렸어요'), findsOneWidget);
    expect(find.textContaining('금융통화위원회'), findsNothing);

    await _tap(tester, '정답 볼게요');
    expect(find.text('정답은 2번 한국은행'), findsOneWidget);
    expect(find.textContaining('금융통화위원회'), findsOneWidget);
    expect(find.text('광고 보고 다시 풀기 · 15초'), findsNothing);

    await _tap(tester, '이 퀴즈 유익했어요');
    expect(find.text('유익했다고 남겼어요'), findsOneWidget);
  });

  testWidgets('오래 쉬다 와서 먹이를 주면 반가워한다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [petProvider.overrideWith(_LongAway.new)],
    );
    await tester.tap(find.bySemanticsLabel('펫'));
    await tester.pumpAndSettle();
    expect(find.text('기다렸어요'), findsWidgets);

    await tester.tap(find.text('먹이 주기').first);
    await tester.pump();
    expect(find.text(petReunionLine), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('펫 방에서 놀아 주면 애정도가 오르고 하루 5번까지', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, '펫');
    expect(find.text('애정도 Lv.2 친구'), findsOneWidget);
    await _tap(tester, '놀아주기 3/5');
    expect(find.text('놀아주기 2/5'), findsOneWidget);
    await _tap(tester, '놀아주기 2/5');
    await _tap(tester, '놀아주기 1/5');
    expect(find.text('내일 또 놀아요'), findsOneWidget);
  });

  testWidgets('펫을 쓰다듬으면 반응한다', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('펫'));
    await tester.pumpAndSettle();

    // 예시 펫은 9시간 전에 먹어서 배고픈 상태
    await tester.tap(find.bySemanticsLabel('콩떡 쓰다듬기'));
    await tester.pump();
    final hungryLines = petTouchLines[Hunger.hungry]!;
    expect(
      find.byWidgetPredicate((w) => w is Text && hungryLines.contains(w.data)),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('광고를 다 보면 홈에서 포인트 충전소로 이어진다', (tester) async {
    await _pumpApp(tester, overrides: [adProvider.overrideWith(_AdDone.new)]);
    expect(find.text('광고 보기'), findsNothing);
    await _tap(tester, '포인트 충전소');
    expect(find.text('지금 모을 수 있는 포인트'), findsOneWidget);
  });

  testWidgets('포인트가 모자라면 교환 화면에서 채울 수 있는 미션을 보여 준다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [walletProvider.overrideWith(_LowWallet.new)],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    // 아이스 아메리카노 4,700P → 3,700P 모자람 → 4,200P 펫보험 견적(3분)
    unawaited(
      container.read(routerProvider).push(AppRoutes.exchange('iced-americano')),
    );
    await tester.pumpAndSettle();
    expect(find.text('3,700P가 모자라요'), findsOneWidget);
    expect(find.text('펫보험 무료 견적 받기'), findsOneWidget);

    await _tap(tester, '펫보험 무료 견적 받기');
    expect(find.text('참여하고 4,200P 받기'), findsOneWidget);
  });

  testWidgets('소멸 전에 바꾸기는 지금 바꿀 수 있는 상품만 보여 준다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [walletProvider.overrideWith(_MidWallet.new)],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(container.read(routerProvider).push(AppRoutes.points));
    await tester.pumpAndSettle();
    // 이번 달 적립·사용 합계 (12월 9일 기준 샘플 내역: 적립 3,009P, 사용 5,200P)
    expect(find.text('12월 적립 +3,009P · 사용 −5,200P'), findsOneWidget);

    await _tap(tester, '소멸 전에 바꾸기');
    // 5,000P: 아메리카노(4,700)·편의점 3천원권(3,000)·5천원권(5,000)만
    expect(find.text('아이스 아메리카노 T'), findsOneWidget);
    expect(find.text('편의점 5천원권'), findsOneWidget);
    expect(find.text('카페 라떼 T'), findsNothing);
    expect(find.text('모바일 상품권 1만원'), findsNothing);

    await _tap(tester, '전체');
    expect(find.text('카페 라떼 T'), findsOneWidget);
  });

  testWidgets('혜택 탭 맨 위에 오늘 받은 포인트와 더 받을 수 있는 포인트', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, '혜택');
    // 샘플: 오늘 5P. 남은 것: 퀴즈 2개(2P) + 광고 7번 × 기대값 2P = 16P (출석은 아직 → +1P)
    expect(find.text('5P'), findsWidgets);
    expect(find.text('약 17P'), findsOneWidget);
    // 세 덩어리로 나눈다: 오늘 받기 · 크게 모으기 · 쓰기
    for (final g in ['1. 오늘 받기', '2. 크게 모으기', '3. 쓰기']) {
      expect(
        find.bySemanticsLabel(RegExp('^${RegExp.escape(g)}')),
        findsOneWidget,
      );
    }
    // 강아지와 사는 예시 사용자라 반려 미션부터
    expect(find.text('반려인에게 맞는 미션부터 골라 드려요'), findsOneWidget);
  });

  testWidgets('MY에 나의 기록, 펫 탭 목표 카드에 오늘 먹인 양', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, 'MY');
    expect(find.bySemanticsLabel('함께한 날 24일'), findsOneWidget);
    expect(find.bySemanticsLabel('모은 포인트 17,680P'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^받은 기프티콘 \d+개$')), findsOneWidget);

    await _tap(tester, '펫');
    expect(find.text('오늘 먹인 양'), findsOneWidget);
    expect(find.text('3개'), findsOneWidget);
    expect(find.text('어제는 98개'), findsOneWidget);
  });

  testWidgets('혜택 탭에서 퀴즈 시리즈를 하루 한 문제씩 푼다', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, '혜택');
    expect(find.text('강아지 상식 3/10'), findsOneWidget);
    expect(find.text('고양이 상식 3/10'), findsOneWidget);
    await _tap(tester, '강아지 상식 3/10');

    expect(find.text('3번째 문제 · 연속 정답 2개'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('3번 발바닥'));
    await tester.pumpAndSettle();
    expect(find.text('정답이에요!'), findsOneWidget);
    expect(find.text('내일 4번째 문제가 열려요'), findsOneWidget);

    await _tap(tester, '확인');
    expect(find.text('내일 다음 문제 · 연속 정답 3개'), findsOneWidget);
  });

  testWidgets('홈에서 펫이 먼저 오늘의 한 줄을 건넨다', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    final line = container.read(petNewsProvider);
    expect(find.bySemanticsLabel(RegExp(RegExp.escape(line))), findsWidgets);
  });

  testWidgets('쇼핑 적립은 되면 알려주세요로 신청을 받는다', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('혜택'));
    await tester.pumpAndSettle();
    // 광고 칸에도 같은 글자가 있어 아래쪽(쇼핑 적립) 버튼을 누른다
    final notify = find.text('되면 알려주세요').last;
    await tester.ensureVisible(notify);
    await tester.pumpAndSettle();
    await tester.tap(notify);
    await tester.pump();
    expect(find.text('쇼핑 적립이 열리면 알려 드릴게요'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('알림 신청했어요'), findsOneWidget);
    await tester.tap(find.text('커피').last);
    // 앞 안내가 내려간 뒤 새 안내가 뜬다
    await tester.pumpAndSettle();
    expect(find.text('이미 신청했어요. 열리면 알려 드릴게요'), findsOneWidget);
  });

  testWidgets('제휴 상품과 충전소 미션에는 광고라고 밝힌다', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('혜택'));
    await tester.pumpAndSettle();
    expect(find.textContaining('광고 · '), findsWidgets);
    expect(find.text('광고'), findsWidgets);
  });

  testWidgets('알림 받기를 누르면 권한을 묻고 온보딩을 마친다', (tester) async {
    var asked = 0;
    final store = MemorySessionStore(
      const SessionState(loggedIn: true, onboarded: false),
    );
    await _pumpApp(
      tester,
      store: store,
      overrides: [
        notificationPermissionProvider.overrideWithValue(() async {
          asked++;
          return true;
        }),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    container.read(routerProvider).go(AppRoutes.notifyAsk);
    await tester.pumpAndSettle();

    await _tap(tester, '알림 받기');
    expect(asked, 1);
    expect(store.load(), _onboarded);
  });

  testWidgets('미션을 하면 상자가 오고, 상자 3개를 열면 오늘 할 일 4칸이 다 찬다', (tester) async {
    // 점심 밥 시간
    await _pumpApp(tester, now: DateTime(2026, 12, 9, 12));
    expect(find.text('오늘 할 일 0/4'), findsOneWidget);
    expect(find.text('지금 점심밥 시간'), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    final adsBefore = container.read(adProvider).watchedToday;
    container.read(attendanceProvider.notifier).attend();
    await container.read(quizProvider(QuizKind.daily).notifier).answer(1);
    container.read(petProvider.notifier).feed();
    await tester.pumpAndSettle();

    // 미션 순서대로 하나씩 "도착했어요"를 묻는다
    expect(find.text('출석 상자가 도착했어요'), findsOneWidget);
    final food = container.read(walletProvider).food;
    await _tap(tester, '광고 보고 열기 · 15초');
    final bonus = container.read(missionBoxProvider).lastBonus!;
    expect(container.read(walletProvider).food, food + adFood);
    expect(
      container.read(walletProvider).history.first.title,
      PointTitle.missionBox,
    );
    expect(find.text('출석 상자에서 먹이 $adFood개와 ${bonus}P가 나왔어요'), findsOneWidget);

    expect(find.text('점심밥 상자가 도착했어요'), findsOneWidget);
    await _tap(tester, '나중에 열기');
    expect(find.text('퀴즈 상자가 도착했어요'), findsOneWidget);
    await _tap(tester, '나중에 열기');
    expect(find.text('오늘 할 일 3/4'), findsOneWidget);

    // 안 연 상자는 배지에서 연다
    await tester.tap(find.bySemanticsLabel('열지 않은 상자 2'));
    await tester.pumpAndSettle();
    expect(find.text('오늘 받은 미션 상자'), findsOneWidget);
    await _tap(tester, '열기 · 15초');
    await _tap(tester, '열기 · 15초');
    expect(find.text('열기 · 15초'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // 상자 광고는 간식 광고 횟수에 들어가지 않는다
    expect(container.read(adProvider).watchedToday, adsBefore);
    expect(find.text('오늘 할 일 4/4'), findsOneWidget);
    final before = container.read(walletProvider).food;
    await _tap(tester, '상자 열기');
    expect(container.read(walletProvider).food, before + todayBoxFood);
    expect(find.text('오늘 상자를 열었어요. 내일 또 만나요!'), findsOneWidget);
  });

  testWidgets('광고를 못 보면 상자는 닫힌 채로 남는다', (tester) async {
    await _pumpApp(
      tester,
      now: DateTime(2026, 12, 9, 12),
      overrides: [
        rewardedAdProvider.overrideWithValue(() async => AdOutcome.notLoaded),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    container.read(attendanceProvider.notifier).attend();
    await tester.pumpAndSettle();
    await tester.tap(find.text('광고 보고 열기 · 15초'));
    await tester.pump();
    expect(find.text(adNotLoadedMessage), findsOneWidget);
    await tester.pumpAndSettle();
    expect(container.read(unopenedBoxesProvider), [BoxSource.attendance]);
    expect(find.bySemanticsLabel('열지 않은 상자 1'), findsWidgets);
  });

  testWidgets('공지는 종류별로 골라 보고, 첫 교환 전에 본인인증 순서를 알려 준다', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(container.read(routerProvider).push(AppRoutes.notices));
    await tester.pumpAndSettle();
    await _tap(tester, '이벤트');
    expect(find.text('아직 이벤트 공지가 없어요'), findsOneWidget);
    await _tap(tester, '전체');
    expect(find.text('아직 이벤트 공지가 없어요'), findsNothing);

    unawaited(
      container.read(routerProvider).push(AppRoutes.exchange('iced-americano')),
    );
    await tester.pumpAndSettle();
    expect(find.text('1. 이름·생년월일·통신사·휴대폰 번호 입력'), findsOneWidget);
    expect(find.text('1분쯤 걸려요. 인증 정보는 본인 확인과 중복 가입 확인에만 써요.'), findsOneWidget);
  });

  testWidgets('목표 상품을 정하면 홈 포인트 카드에 진행이 보인다', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(
      container
          .read(routerProvider)
          .push(AppRoutes.exchange('gift-card-10000')),
    );
    await tester.pumpAndSettle();
    await _tap(tester, '목표로 정하기');
    expect(find.text('목표에서 빼기'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('뒤로'));
    await tester.pumpAndSettle();

    // 12,480P 라 1만 원 상품권은 바로 바꿀 수 있다
    expect(find.text('지금 바꿀 수 있어요'), findsOneWidget);
  });

  testWidgets('광고가 모자라면 이유와 함께 광고 보기를 안내한다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [
        exchangeGateProvider.overrideWithValue(
          const ExchangeGateState(ExchangeGate.needAds, adsNeeded: 2),
        ),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(
      container.read(routerProvider).push(AppRoutes.exchange('iced-americano')),
    );
    await tester.pumpAndSettle();
    expect(find.text('광고 2번 더 보면 교환할 수 있어요'), findsOneWidget);
    expect(find.text('광고 보기 · 15초'), findsOneWidget);
  });

  testWidgets('MY 고객센터에서 자주 묻는 질문을 펼치고 1:1 문의를 보낸다', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.bySemanticsLabel('MY'));
    await tester.pumpAndSettle();
    await _tap(tester, '고객센터');

    await _tap(tester, '기프티콘은 언제 와요?');
    expect(find.textContaining('교환하고 3영업일 안에'), findsOneWidget);

    await _tap(tester, '1:1 문의하기');
    await _tap(tester, '교환·기프티콘');
    await tester.enterText(find.byType(EditableText), '기프티콘이 아직 안 왔어요');
    await tester.pumpAndSettle();
    await _tap(tester, '보내기');
    expect(find.text('자주 묻는 질문'), findsOneWidget);
  });

  testWidgets('1:1 문의를 못 보내면 화면을 닫지 않고 다시 보내게 한다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [
        inquiryRepositoryProvider.overrideWithValue(_FailingInquiries()),
      ],
    );
    await tester.tap(find.bySemanticsLabel('MY'));
    await tester.pumpAndSettle();
    await _tap(tester, '고객센터');
    await _tap(tester, '1:1 문의하기');
    await tester.enterText(find.byType(EditableText), '기프티콘이 아직 안 왔어요');
    await tester.pumpAndSettle();
    await tester.tap(find.text('보내기'));
    await tester.pump();
    await tester.pump();
    expect(find.text('문의를 보내지 못했어요. 잠시 뒤 다시 보내 주세요'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('기프티콘이 아직 안 왔어요'), findsOneWidget);
  });

  testWidgets('어제 쉬었으면 광고 보고 연속을 지킬 수 있다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [attendanceProvider.overrideWith(_MissedYesterday.new)],
    );
    await _tap(tester, '출석하기');
    expect(find.text('어제 쉬었어요.\n12일 연속을 지킬까요?'), findsOneWidget);
    await _tap(tester, '광고 보고 지키기 · 15초');
    expect(find.text('12일 연속을 지켰어요. 오늘로 13일째!'), findsOneWidget);
  });

  testWidgets('광고를 못 불러오면 안내하고 연속 지키기·출석을 하지 않는다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [
        attendanceProvider.overrideWith(_MissedYesterday.new),
        rewardedAdProvider.overrideWithValue(() async => AdOutcome.notLoaded),
      ],
    );
    await _tap(tester, '출석하기');
    await tester.tap(find.text('광고 보고 지키기 · 15초'));
    await tester.pump();
    expect(find.text(adNotLoadedMessage), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('12일 연속을 지켰어요. 오늘로 13일째!'), findsNothing);
    // 아직 출석 전이라 다시 해 볼 수 있다
    expect(find.text('출석하기'), findsOneWidget);
  });

  testWidgets('광고를 끝까지 보지 않으면 광고 수도 보상도 그대로다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [
        adProvider.overrideWith(_AdReady.new),
        rewardedAdProvider.overrideWithValue(() async => AdOutcome.closedEarly),
      ],
    );
    expect(find.text('더기 간식 받기 3/$adDailyLimit'), findsOneWidget);
    await tester.tap(find.text('광고 보기'));
    await tester.pump();
    expect(find.text(adClosedEarlyMessage), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('더기 간식 받기 3/$adDailyLimit'), findsOneWidget);
  });

  testWidgets('광고 버튼에는 보상과 길이를 먼저 적는다', (tester) async {
    expect(adLabel('먹이 $adFood개 받기'), '광고 보고 먹이 10개 받기 · 15초');
    await _pumpApp(tester, overrides: [adProvider.overrideWith(_AdReady.new)]);
    await tester.tap(find.text('광고 보기'));
    await tester.pumpAndSettle();
    // 끝까지 보면 보너스 화면과 광고 수가 오른다
    expect(find.textContaining('먹이 $adFood개도 함께 받았어요'), findsOneWidget);
    expect(find.bySemanticsLabel('콩떡이 기뻐해요'), findsOneWidget);
  });

  testWidgets('연속 지키기는 7일에 한 번이라 다시 시작만 할 수 있다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [attendanceProvider.overrideWith(_ProtectedRecently.new)],
    );
    await _tap(tester, '출석하기');
    expect(find.text('광고 보고 지키기 · 15초'), findsNothing);
    expect(
      find.text('연속 지키기는 7일에 한 번이에요. 다음은 12월 13일부터 쓸 수 있어요.'),
      findsOneWidget,
    );
    await _tap(tester, '1일째 출석하기');
    expect(find.text('1일째 출석했어요'), findsOneWidget);
  });

  testWidgets('알림함은 종류별로 나눠 본다', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(container.read(routerProvider).push(AppRoutes.inbox));
    await tester.pumpAndSettle();
    expect(find.text('광고 보너스 확률표를 공개해요'), findsOneWidget);
    await _tap(tester, '교환');
    expect(find.text('편의점 3천원권, 확인이 더 필요해요'), findsOneWidget);
    expect(find.text('광고 보너스 확률표를 공개해요'), findsNothing);
  });

  testWidgets('탈퇴는 사라지는 것을 알리고 이유는 골라도 안 골라도 된다', (tester) async {
    final store = MemorySessionStore(_onboarded);
    await _pumpApp(tester, store: store);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(container.read(routerProvider).push(AppRoutes.settings));
    await tester.pumpAndSettle();
    await _tap(tester, '탈퇴하기');

    expect(find.text('· 포인트 12,480P'), findsOneWidget);
    await _tap(tester, '광고가 너무 많아요');
    // 확인 체크 전에는 탈퇴할 수 없다
    await _tap(tester, '포인트와 기프티콘이 모두 사라지는 걸 확인했어요');
    await tester.tap(find.text('탈퇴하기').last);
    await tester.pumpAndSettle();
    expect(find.text('정말 탈퇴할까요?'), findsOneWidget);
    await tester.tap(find.text('탈퇴하기').last);
    await tester.pumpAndSettle();
    expect(find.text('카카오 로그인'), findsOneWidget);
  });

  testWidgets('밥 시간 알림은 아침·저녁만 켜져 있다', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    final prefs = container.read(notificationPrefsProvider);
    expect(prefs, contains(PushKind.mealBreakfast));
    expect(prefs, contains(PushKind.mealDinner));
    expect(prefs, isNot(contains(PushKind.mealLunch)));
  });

  testWidgets('기프티콘·포인트 알림은 끌 수 없고 항상 켜져 있다', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    final locked = PushKind.values.where((k) => k.locked).toList();
    expect(locked, [
      PushKind.giftArrived,
      PushKind.giftExpiry,
      PushKind.pointExpiry,
    ]);
    final controller = container.read(notificationPrefsProvider.notifier);
    for (final k in locked) {
      controller.toggle(k);
      expect(container.read(notificationPrefsProvider), contains(k));
    }
    // 새로 넣은 종류는 기본으로 켜져 있고 끌 수 있다
    expect(
      container.read(notificationPrefsProvider),
      contains(PushKind.goalReady),
    );
    controller.toggle(PushKind.streak);
    expect(
      container.read(notificationPrefsProvider),
      isNot(contains(PushKind.streak)),
    );

    unawaited(
      container.read(routerProvider).push(AppRoutes.notificationSettings),
    );
    await tester.pumpAndSettle();
    expect(find.text('항상 켜짐'), findsNWidgets(3));
    expect(find.text('목표 상품 교환 가능'), findsOneWidget);
  });

  testWidgets('알림함은 90일이 지난 알림을 보이지 않는다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [
        inboxProvider.overrideWith(
          (ref) => [
            InboxItem(
              kind: InboxKind.reward,
              title: '오래된 알림',
              body: '',
              at: _now.subtract(const Duration(days: inboxKeepDays)),
            ),
            InboxItem(
              kind: InboxKind.reward,
              title: '최근 알림',
              body: '',
              at: _now.subtract(const Duration(days: inboxKeepDays - 1)),
            ),
          ],
        ),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(container.read(routerProvider).push(AppRoutes.inbox));
    await tester.pumpAndSettle();
    expect(find.text('오래된 알림'), findsNothing);
    expect(find.text('최근 알림'), findsOneWidget);
    expect(find.text('알림은 90일 동안 보관해요'), findsOneWidget);
  });

  testWidgets('단계 업 화면에 함께한 날을 보여 준다', (tester) async {
    await _pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DuckApp)),
    );
    unawaited(container.read(routerProvider).push(AppRoutes.petStageUp));
    await tester.pumpAndSettle();
    // 시안 예시는 23일 전에 데려왔다 → 24일째
    expect(find.textContaining('함께한 지 24일'), findsOneWidget);
  });
}
