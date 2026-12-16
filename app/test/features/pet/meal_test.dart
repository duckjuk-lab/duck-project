import 'package:duck_app/features/pet/application/pet.dart';
import 'package:flutter_test/flutter_test.dart';

PetState _pet({Set<Meal> meals = const {}}) => PetState(
  name: '콩떡',
  species: PetSpecies.dog,
  totalFed: 0,
  lastFedAt: DateTime(2026, 12, 9, 6),
  fedToday: 0,
  mealsToday: meals,
);

void main() {
  test('펫 이름은 확정안의 콩떡·인절미·두부다', () {
    expect(PetSpecies.values.map((s) => s.petName), ['콩떡', '인절미', '두부']);
  });

  group('홈 펫 카드 밥 시간 배지', () {
    test('밥 시간 안이면 지금 끼니를 보인다', () {
      final now = DateTime(2026, 12, 9, 8);
      expect(mealStatusLabel(_pet(), now), '지금 아침밥 시간');
      expect(mealStatusLabel(_pet(meals: {Meal.breakfast}), now), '아침밥 먹었어요');
    });

    test('밥 시간 밖이면 다음 끼니까지 남은 시간을 보인다', () {
      expect(mealStatusLabel(_pet(), DateTime(2026, 12, 9, 6)), '아침까지 1시간');
      expect(
        mealStatusLabel(_pet(), DateTime(2026, 12, 9, 14, 30)),
        '저녁까지 4시간',
      );
      expect(
        mealStatusLabel(_pet(), DateTime(2026, 12, 9, 10, 40)),
        '점심까지 20분',
      );
    });

    test('저녁 밥 시간이 끝나면 내일 아침을 보인다', () {
      expect(mealStatusLabel(_pet(), DateTime(2026, 12, 9, 21)), '내일 아침 7시');
      expect(
        mealStatusLabel(_pet(), DateTime(2026, 12, 9, 23, 59)),
        '내일 아침 7시',
      );
    });
  });
}
