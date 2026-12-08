import 'package:duck_app/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('홈에서 각 기능 화면으로 이동한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: DuckApp()));

    expect(find.text('홈 · local'), findsOneWidget);

    await tester.tap(find.text('미션'));
    await tester.pumpAndSettle();

    expect(find.textContaining('claim_mission'), findsOneWidget);
  });
}
