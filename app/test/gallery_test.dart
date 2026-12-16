import 'package:duck_app/app/gallery.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// 브라우저 뒤로가기·앞으로가기처럼 주소를 바꾼다
Future<void> _browserGoesTo(WidgetTester tester, String location) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation',
    const JSONMethodCodec().encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': location, 'state': null}),
    ),
    (_) {},
  );
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('화면 모음의 모든 칸이 오류 없이 그려진다', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('덕분에 화면 모음'), findsOneWidget);

    // 아래로 내리며 모든 칸을 한 번씩 그린다 (미리보기 안에도 스크롤이 있어 바깥 것만 움직인다)
    final outer = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final count = gallerySections.fold(0, (n, s) => n + s.entries.length);
    while (outer.position.pixels < outer.position.maxScrollExtent) {
      outer.position.jumpTo(outer.position.pixels + 400);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    }
    expect(count, greaterThan(40));
  });

  testWidgets('칸을 누르면 화면 전체로 열리고, 시트는 그 화면 안에 뜬다', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(seconds: 1));
    const title = '어제 쉬어서 연속이 끊김';
    await tester.scrollUntilVisible(
      find.text(title),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    // 제목이 화면 맨 아래에 걸리지 않게 조금 더 내린다
    final outer = tester.state<ScrollableState>(find.byType(Scrollable).first);
    outer.position.jumpTo(outer.position.pixels + 300);
    await tester.pump();
    await tester.tap(find.text(title));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('목록'), findsOneWidget);
    // 목록은 가려져 있다
    expect(find.text('덕분에 화면 모음'), findsNothing);

    // 크게 연 화면(마지막에 그려진 것)의 출석하기
    await tester.tap(find.text('출석하기').last);
    await tester.pump(const Duration(seconds: 1));
    final sheet = find.text('어제 쉬었어요.\n12일 연속을 지킬까요?');
    expect(sheet, findsOneWidget);
    // 시트가 폰 화면 안에 있다 (화면 모음 전체 폭으로 뜨지 않음)
    expect(tester.getSize(find.text('광고 보고 지키기 · 15초')).width, lessThan(400));
  });

  testWidgets('목록 버튼·브라우저 뒤로가기로 보던 위치의 목록에 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // 브라우저 주소에 적힌 값
    final urls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      (call) async {
        if (call.method == 'routeInformationUpdated') {
          urls.add((call.arguments as Map)['uri'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        null,
      ),
    );

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(seconds: 1));
    final outer = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final roulette = find.text('룰렛').hitTestable();
    await tester.scrollUntilVisible(
      roulette,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final scrolled = outer.position.pixels;
    expect(scrolled, greaterThan(0));
    await tester.tap(roulette);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('목록'), findsOneWidget);

    expect(urls.last, '/gallery/2-2');

    await tester.tap(find.text('목록'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('목록'), findsNothing);
    expect(urls.last, '/gallery');
    expect(find.text('덕분에 화면 모음', skipOffstage: false), findsOneWidget);
    expect(outer.position.pixels, scrolled);

    // 다시 열고 브라우저 뒤로가기
    await tester.tap(roulette);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('목록'), findsOneWidget);
    await _browserGoesTo(tester, '/gallery');
    expect(find.text('목록'), findsNothing);
    expect(outer.position.pixels, scrolled);

    // 앞으로가기·공유한 주소처럼 칸 번호로 바로 연다
    await _browserGoesTo(tester, '/gallery/1-0');
    expect(find.text('목록'), findsOneWidget);
    // 없는 번호는 목록
    await _browserGoesTo(tester, '/gallery/99-0');
    expect(find.text('목록'), findsNothing);
  });

  testWidgets('폰 화면에서는 꽉 채워 열고, 목록 버튼은 하단 탭바를 가리지 않는다', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(seconds: 1));
    await _browserGoesTo(tester, '/gallery/1-0');

    final back = tester.getRect(find.text('목록'));
    expect(back.right, greaterThan(375 - 60)); // 오른쪽 아래
    // 하단 탭(홈·혜택·펫·MY) 위에 있다
    final tab = tester.getRect(find.text('MY').last);
    expect(back.bottom, lessThan(tab.top));
    // 앱 화면이 폭 전체를 쓴다 (폰 틀 없이)
    expect(tab.right, greaterThan(300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('폰에서는 오른쪽 끝 손잡이: 처음에 펼쳐 보였다가 접히고, 접혀도 누를 수 있다', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(seconds: 1));
    await _browserGoesTo(tester, '/gallery/1-0');
    final handle = find.bySemanticsLabel('화면 모음 목록으로');

    // 처음엔 `‹ 목록`, 화면 오른쪽 끝에 붙어 있다
    expect(find.text('목록'), findsOneWidget);
    expect(tester.getRect(handle).right, 375);

    // 잠시 뒤 `‹` 만 남기고 접힌다
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('목록'), findsNothing);
    final folded = tester.getRect(handle);
    expect(folded.right, 375);
    // 보이는 손잡이는 좁아도 누르는 자리는 손가락 크기
    expect(folded.width, greaterThanOrEqualTo(44));

    await tester.tap(handle);
    await tester.pump(const Duration(seconds: 1));
    expect(handle, findsNothing);
    expect(find.text('덕분에 화면 모음'), findsOneWidget);
  });

  testWidgets('PC 에서는 폰 틀 옆에 접히지 않는 목록 버튼', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GalleryApp());
    await tester.pump(const Duration(seconds: 1));
    await _browserGoesTo(tester, '/gallery/1-0');
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('목록'), findsOneWidget);
    // 폰 틀(가운데 390) 바깥 오른쪽
    expect(tester.getRect(find.text('목록')).left, greaterThan((1400 + 390) / 2));
  });
}
