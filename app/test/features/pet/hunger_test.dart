import 'package:duck_app/features/pet/application/pet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('마지막 먹이 이후 시간으로 배부름 상태를 정한다', () {
    expect(
      Hunger.fromElapsed(const Duration(hours: 3, minutes: 59)),
      Hunger.full,
    );
    expect(Hunger.fromElapsed(const Duration(hours: 4)), Hunger.peckish);
    expect(Hunger.fromElapsed(const Duration(hours: 8)), Hunger.hungry);
  });
}
