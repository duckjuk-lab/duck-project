import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/rewards/application/reward_rules.dart';
import 'package:flutter_test/flutter_test.dart';

PetState _pet(int totalFed) => PetState(
  name: '펫',
  species: PetSpecies.dog,
  totalFed: totalFed,
  lastFedAt: DateTime(2026),
  fedToday: 0,
);

void main() {
  test('먹이 400개마다 한 단계, 2,000개면 다 자란다', () {
    expect(_pet(0).stage, 1);
    expect(_pet(399).stage, 1);
    expect(_pet(400).stage, 2);
    expect(_pet(1008).stage, 3);
    expect(_pet(1008).stageProgress, closeTo(0.52, 0.001));
    expect(_pet(1999).stage, 5);
    expect(_pet(1999).grown, isFalse);
    expect(_pet(petGrowFood).grown, isTrue);
    expect(_pet(petGrowFood).stage, petStages);
    expect(_pet(petGrowFood + 10).stageProgress, 1);
  });

  test('다음 단계·다 자랄 때까지 남은 먹이와 날', () {
    expect(_pet(1008).foodToNextStage, 192);
    expect(_pet(1900).foodToNextStage, 100);
    expect(_pet(1008).foodToGrow, 992);
    // 하루 110개(광고 10회 100 + 퀴즈 5 + 출석 5) 기준
    expect(expectedDailyFood, 110);
    expect(_pet(1008).daysToFullyGrown, 10);
    expect(_pet(0).daysToFullyGrown, 19);
    expect(_pet(petGrowFood).daysToFullyGrown, 0);
  });
}
