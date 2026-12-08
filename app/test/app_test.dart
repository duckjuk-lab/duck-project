import 'package:duck_app/app/app.dart';
import 'package:duck_app/core/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 9, 10);

Future<void> _pumpApp(WidgetTester tester) async {
  // 시안 기준 화면 (390 x 844)
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [clockProvider.overrideWithValue(() => _now)],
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
  testWidgets('온보딩을 마치면 고른 펫 이름으로 홈이 열린다', (tester) async {
    await _pumpApp(tester);

    expect(find.text('덕분에'), findsOneWidget);
    await _tap(tester, '카카오 로그인');

    // 필수 동의 전에는 다음으로 갈 수 없다
    await _tap(tester, '다음');
    expect(find.text('필수 항목 모두 동의'), findsOneWidget);
    await _tap(tester, '필수 항목 모두 동의');
    await _tap(tester, '다음');

    expect(find.text('1 / 4'), findsOneWidget);
    await _tap(tester, '고양이랑 살아요');
    await _tap(tester, '다음');

    expect(find.text('2 / 4'), findsOneWidget);
    await _tap(tester, '고양이');
    await _tap(tester, '다음');

    expect(find.text('고양이 이름을 지어주세요'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '나비');
    await tester.pumpAndSettle();
    await _tap(tester, '나비로 할게요');

    expect(find.text('나비를 만났어요\n5P를 드릴게요'), findsOneWidget);
    await _tap(tester, '시작하기');

    expect(find.text('나비'), findsWidgets);
    expect(find.text('12,480P'), findsOneWidget);
  });

  testWidgets('홈에서 출석하면 5P와 먹이 1개를 받는다', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, '카카오 로그인');
    await _tap(tester, '필수 항목 모두 동의');
    await _tap(tester, '다음');
    // 단계 머리의 뒤로 버튼은 온보딩을 건너뛴다
    await tester.tap(find.bySemanticsLabel('건너뛰기'));
    await tester.pumpAndSettle();

    expect(find.text('배고파요…'), findsOneWidget);
    await _tap(tester, '출석하기');

    expect(find.text('4일째 출석했어요'), findsOneWidget);
    expect(find.text('사흘만 더 오면 선물 상자를 열 수 있어요'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('닫기'));
    await tester.pumpAndSettle();
    expect(find.text('12,485P'), findsOneWidget);
    expect(find.text('먹이 13개 있어요'), findsOneWidget);
    expect(find.text('4일째 출석했어요'), findsOneWidget);
  });

  testWidgets('퀴즈를 맞히면 포인트가 쌓이고, 포인트로 상품을 교환한다', (tester) async {
    await _pumpApp(tester);
    await _tap(tester, '카카오 로그인');
    await _tap(tester, '필수 항목 모두 동의');
    await _tap(tester, '다음');
    await tester.tap(find.bySemanticsLabel('건너뛰기'));
    await tester.pumpAndSettle();

    await _tap(tester, '오늘의 퀴즈');
    await _tap(tester, '한국은행');
    expect(find.text('정답이에요, 2P와 먹이 1개!'), findsOneWidget);
    await _tap(tester, '다음에 할게요');
    expect(find.text('12,482P'), findsOneWidget);

    await _tap(tester, '아이스 아메리카노 T');
    expect(find.text('7,782P'), findsOneWidget);
    await _tap(tester, '본인인증하고 교환하기');

    expect(find.text('기프티콘'), findsOneWidget);
    await _tap(tester, '사용 완료로 표시하기');
    expect(find.text('7,782P'), findsOneWidget);
  });
}
