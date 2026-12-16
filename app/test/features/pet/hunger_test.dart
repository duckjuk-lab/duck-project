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
    expect(Hunger.fromElapsed(const Duration(hours: 47)), Hunger.hungry);
  });

  test('48시간 넘게 안 오면 배고픔 대신 기다렸어요', () {
    expect(Hunger.fromElapsed(const Duration(hours: 48)), Hunger.waiting);
    expect(Hunger.fromElapsed(const Duration(days: 30)), Hunger.waiting);
    expect(Hunger.waiting.label, '기다렸어요');
  });

  test('모든 배부름 상태에 쓰다듬기 대사가 있다', () {
    for (final h in Hunger.values) {
      expect(petTouchLines[h], isNotEmpty);
      // 반응이 기본 말풍선과 같으면 쓰다듬어도 바뀐 게 안 보인다
      expect(petTouchLines[h], isNot(contains(h.label)));
    }
  });

  test('배고픔 푸시 문구는 펫 이름에 맞는 조사를 쓴다', () {
    expect(petHungryPush('초코'), '초코가 배고파해요');
    expect(petHungryPush('콩떡'), '콩떡이 배고파해요');
    expect(petHungryPush('인절미'), '인절미가 배고파해요');
    expect(petHungryPush('콩'), '콩이 배고파해요');
  });
}
