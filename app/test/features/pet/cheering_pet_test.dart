import 'package:duck_app/core/design/app_icon.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/pet/presentation/cheering_pet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) =>
      tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: CheeringPet(species: PetSpecies.cat, name: '인절미'),
            ),
          ),
        ),
      );

  testWidgets('통통 뛰고 나면 하트 하나가 남는다', (tester) async {
    await pump(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('인절미가 기뻐해요'), findsOneWidget);
    final visible = tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byType(AppIcon),
            matching: find.byType(Opacity),
          ),
        )
        .where((o) => o.opacity > 0);
    expect(visible.length, 1);
  });

  testWidgets('움직임 줄이기면 바로 끝난 모습', (tester) async {
    await pump(tester, reduceMotion: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
