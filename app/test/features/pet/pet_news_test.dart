import 'package:duck_app/features/pet/application/pet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-12-09 수요일 14시
  final wed = DateTime(2026, 12, 9, 14);

  PetState pet({int totalFed = 1008, DateTime? lastFedAt}) => PetState(
    name: '멍뭉이',
    species: PetSpecies.dog,
    totalFed: totalFed,
    lastFedAt: lastFedAt ?? wed.subtract(const Duration(hours: 2)),
    fedToday: 0,
  );

  test('단계 업이 가까우면 남은 먹이를 먼저 말한다', () {
    final line = petNewsLine(
      pet(totalFed: foodPerStage * 3 - 12),
      streak: 14,
      now: wed,
    );
    expect(line, '먹이 12개만 더 먹으면 청소년이 돼요!');
  });

  test('연속 출석 7의 배수를 축하한다', () {
    expect(petNewsLine(pet(), streak: 14, now: wed), '우리 벌써 14일째예요');
  });

  test('3일 넘게 쉬고 오면 반가워한다', () {
    final line = petNewsLine(
      pet(lastFedAt: wed.subtract(const Duration(days: 4))),
      streak: 3,
      now: wed,
    );
    expect(line, '기다렸어요! 보고 싶었어요');
  });

  test('요일·시간대 문구에는 종마다 울음소리가 붙는다', () {
    final monday = DateTime(2026, 12, 7, 14);
    expect(petNewsLine(pet(), streak: 3, now: monday), '월요일엔 간식이 더 맛있어요 멍!');
    expect(
      petNewsLine(pet(), streak: 3, now: DateTime(2026, 12, 9, 7)),
      '잘 잤어요? 멍!',
    );
  });

  test('일상 문구는 하루 안에서는 같고 날마다 바뀐다', () {
    final a = petNewsLine(pet(), streak: 3, now: wed);
    final b = petNewsLine(
      pet(),
      streak: 3,
      now: wed.add(const Duration(hours: 3)),
    );
    final thu = petNewsLine(pet(), streak: 3, now: DateTime(2026, 12, 10, 14));
    expect(a, b);
    expect(a, isNot(thu));
  });
}
