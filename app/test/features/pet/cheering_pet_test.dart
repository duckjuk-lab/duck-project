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

  testWidgets('뛰는 동안 하트가 떠오르고, 끝나면 펫만 남는다', (tester) async {
    await pump(tester);
    int visibleHearts() => tester
        .widgetList<Opacity>(
          find.ancestor(
            of: find.byType(AppIcon),
            matching: find.byType(Opacity),
          ),
        )
        .where((o) => o.opacity > 0)
        .length;
    await tester.pump(const Duration(milliseconds: 700));
    expect(visibleHearts(), greaterThan(0));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('인절미가 기뻐해요'), findsOneWidget);
    expect(visibleHearts(), 0);
  });

  testWidgets('움직임 줄이기면 바로 끝난 모습', (tester) async {
    await pump(tester, reduceMotion: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
