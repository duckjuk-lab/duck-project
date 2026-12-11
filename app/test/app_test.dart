import 'package:duck_app/app/app.dart';
import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/rewards/application/reward_rules.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:duck_app/core/design/widgets.dart';

final _now = DateTime(2026, 12, 9, 10);

/// 먹이 1개만 더 주면 다 자라는 펫
class _AlmostGrown extends PetController {
  @override
  PetState build() => super.build().copyWith(totalFed: petGrowFood - 1);
}

/// 온보딩까지 마친 사용자
const _onboarded = SessionState(loggedIn: true, onboarded: true);

Future<void> _pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  SessionState session = _onboarded,
  SessionStore? store,
}) async {
  // 시안 기준 화면 (390 x 844)
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(() => _now),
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

    expect(find.text('1 / 3'), findsOneWidget);
    await _tap(tester, '고양이랑 살아요');
    await _tap(tester, '다음');

    // 이름은 짓지 않고 펫마다 정해진 이름을 쓴다
    expect(find.text('2 / 3'), findsOneWidget);
    await _tap(tester, '고양이');
    await _tap(tester, '다음');

    final name = PetSpecies.cat.petName;
    expect(find.text('$name를 만났어요\n1P를 드릴게요'), findsOneWidget);
    await _tap(tester, '시작하기');

    expect(find.text(name), findsWidgets);
    expect(find.text('12,480P'), findsOneWidget);
    // 온보딩을 마친 기록이 저장된다
    expect(store.load(), _onboarded);
  });

  testWidgets('온보딩에는 건너뛰기가 없고, 뒤로는 이전 단계로 간다', (tester) async {
    await _pumpApp(tester, session: const SessionState());
    await _tap(tester, '카카오 로그인');
    await _tap(tester, '필수 항목 모두 동의');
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

    await tester.tap(find.bySemanticsLabel('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('12,481P'), findsOneWidget);
    expect(find.text('먹이 17개 있어요'), findsOneWidget);
    expect(find.text('4일째 출석했어요'), findsOneWidget);
  });

  testWidgets('마지막 먹이를 주면 다 자란 축하 화면이 뜬다', (tester) async {
    await _pumpApp(
      tester,
      overrides: [petProvider.overrideWith(_AlmostGrown.new)],
    );

    await _tap(tester, '먹이 주기');
    expect(find.text('1,500원 기프티콘'), findsOneWidget);
    expect(find.text('기프티콘함으로 보내 드렸어요'), findsOneWidget);
  });

  testWidgets('퀴즈를 맞히면 포인트가 쌓이고, 포인트로 상품을 교환한다', (tester) async {
    await _pumpApp(tester);

    await _tap(tester, '오늘의 퀴즈');
    await _tap(tester, '한국은행');
    expect(find.text('정답이에요, 1P와 먹이 5개!'), findsOneWidget);
    await _tap(tester, '다음에 할게요');
    expect(find.text('12,481P'), findsOneWidget);

    await _tap(tester, '아이스 아메리카노 T');
    expect(find.text('7,781P'), findsOneWidget);
    await _tap(tester, '본인인증하고 교환하기');
    // 확인 시트에서 한 번 더 누른다
    expect(find.text('교환하면 포인트가 바로 빠지고, 기프티콘함에 들어가요.'), findsOneWidget);
    // 화면 제목에도 '교환하기' 가 있어 시트 버튼(마지막)을 누른다
    await tester.tap(find.text('교환하기').last);
    await tester.pumpAndSettle();

    expect(find.text('기프티콘'), findsOneWidget);
    await _tap(tester, '사용 완료로 표시하기');
    await _tap(tester, '사용 완료로 표시');
    expect(find.text('7,781P'), findsOneWidget);
  });

  testWidgets('MY 에서 포인트 내역과 기프티콘함을 연다', (tester) async {
    await _pumpApp(tester);

    await _tap(tester, '출석하기');
    await tester.tap(find.bySemanticsLabel('닫기'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('MY'));
    await tester.pumpAndSettle();
    await _tap(tester, '포인트 내역');
    expect(find.text('출석체크'), findsWidgets);
    expect(find.text('+1P'), findsWidgets);
    await _tap(tester, '사용');
    expect(find.text('카페 라떼 T 교환'), findsOneWidget);
    expect(find.text('출석체크'), findsNothing);

    await tester.tap(find.bySemanticsLabel('뒤로'));
    await tester.pumpAndSettle();
    await _tap(tester, '기프티콘함');
    expect(find.text('사용 가능 1'), findsOneWidget);
    await _tap(tester, '사용 완료');
    expect(find.text('다 쓴 기프티콘이 없어요'), findsOneWidget);
  });

  testWidgets('먹이가 없으면 모으는 방법을 알려준다', (tester) async {
    await _pumpApp(tester);

    // 먹이 12개를 다 쓴다
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.text('먹이 주기'));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.text('먹이가 없어요'), findsOneWidget);

    await tester.tap(find.text('먹이 주기'));
    await tester.pumpAndSettle();
    expect(find.text('먹이가 다 떨어졌어요'), findsOneWidget);
  });

  testWidgets('더기 말풍선을 누르면 광고 보기로 이어진다', (tester) async {
    await _pumpApp(tester);

    // 예시 상태는 다음 광고까지 4분 12초가 남아 있다
    await tester.tap(find.byType(MascotBubble).first);
    await tester.pumpAndSettle();
    expect(find.text('4분 12초 뒤에 다시 볼 수 있어요'), findsOneWidget);
  });
}
