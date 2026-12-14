import 'package:duck_app/app/gallery.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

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

  testWidgets('칸을 누르면 크게 열리고, 시트는 그 화면 안에 뜬다', (tester) async {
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
    expect(find.text('닫기'), findsOneWidget);

    // 크게 연 화면(마지막에 그려진 것)의 출석하기
    await tester.tap(find.text('출석하기').last);
    await tester.pump(const Duration(seconds: 1));
    final sheet = find.text('어제 쉬었어요.\n12일 연속을 지킬까요?');
    expect(sheet, findsOneWidget);
    // 시트가 폰 화면 안에 있다 (화면 모음 전체 폭으로 뜨지 않음)
    expect(tester.getSize(find.text('광고 보고 지키기')).width, lessThan(400));
  });
}
