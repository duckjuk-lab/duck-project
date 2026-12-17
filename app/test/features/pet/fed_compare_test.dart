import 'package:duck_app/features/pet/application/pet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PetState fedAt(DateTime at, {required int today, int dayBefore = 0}) =>
      PetState(
        name: '콩떡',
        species: PetSpecies.dog,
        totalFed: 100,
        lastFedAt: at,
        fedToday: today,
        fedDayBefore: dayBefore,
      );

  final now = DateTime(2026, 12, 18, 10);

  test('오늘 먹인 양과 어제 먹인 양은 마지막으로 먹인 날로 가른다', () {
    final todayPet = fedAt(DateTime(2026, 12, 18, 8), today: 5, dayBefore: 90);
    expect((todayPet.fedOn(now), todayPet.fedDayBeforeOn(now)), (5, 90));

    // 어제 마지막으로 먹였으면 어제 양이 "어제"가 되고 오늘은 0
    final yesterdayPet = fedAt(DateTime(2026, 12, 17, 21), today: 40);
    expect(
      (yesterdayPet.fedOn(now), yesterdayPet.fedDayBeforeOn(now)),
      (0, 40),
    );

    // 며칠 쉬었으면 둘 다 0
    final restPet = fedAt(DateTime(2026, 12, 14, 21), today: 40);
    expect((restPet.fedOn(now), restPet.fedDayBeforeOn(now)), (0, 0));
  });

  test('어제보다 한 줄은 적게 먹은 날을 탓하지 않는다', () {
    expect(fedCompareLabel(12, 10), '어제보다 2개 더');
    expect(fedCompareLabel(10, 10), '어제만큼 먹었어요');
    expect(fedCompareLabel(3, 98), '어제는 98개');
    expect(fedCompareLabel(4, 0), '어제보다 4개 더');
    expect(fedCompareLabel(0, 0), '오늘 첫 먹이를 기다려요');
  });
}
