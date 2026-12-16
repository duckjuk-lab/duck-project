import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/pet/application/pet_lines.dart';
import 'package:duck_app/features/pet/presentation/pet_art.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-12-09 수요일 14시
  final wed = DateTime(2026, 12, 9, 14);

  PetState pet({
    int totalFed = 1008,
    int fedToday = 0,
    DateTime? lastFedAt,
    Set<Meal> meals = const {},
    PetSpecies species = PetSpecies.dog,
  }) => PetState(
    name: species.petName,
    species: species,
    totalFed: totalFed,
    lastFedAt: lastFedAt ?? wed.subtract(const Duration(hours: 2)),
    fedToday: fedToday,
    mealsToday: meals,
  );

  List<String> news(
    PetState p, {
    DateTime? now,
    int streak = 3,
    int tasks = 1,
  }) => petNewsCandidates(
    p,
    PetNewsContext(now: now ?? wed, streak: streak, tasksDone: tasks),
  );

  group('문구 수 (확정안 부록 펫 문구 초안)', () {
    test('밥 시간 대사 18개, 단계별 일상 40개', () {
      expect(mealFedLines.values.expand((l) => l), hasLength(15));
      expect(mealMissedLines, hasLength(3));
      expect(petDailyLines.expand((l) => l), hasLength(40));
      for (final lines in petDailyLines) {
        expect(lines, hasLength(8));
      }
    });
  });

  group('펫 소식', () {
    test('상황 문구가 일상 문구보다 먼저, 끝에 종별 끝맺음', () {
      final dog = news(pet());
      expect(dog.first, '배가 빵빵해요 멍!');
      // 상황이 끝나면 단계 일상 8개
      expect(dog.skip(1), hasLength(8));
      expect(news(pet(species: PetSpecies.cat)).first, '배가 빵빵해요 냥');
      expect(news(pet(species: PetSpecies.duck)).first, '배가 빵빵해요 꽥!');
    });

    test('배고픔 상태마다 문구가 다르다', () {
      String first(Duration ago) =>
          news(pet(lastFedAt: wed.subtract(ago))).first;
      expect(first(const Duration(hours: 5)), '슬슬 출출해요 멍!');
      expect(first(const Duration(hours: 9)), '배가 꼬르륵거려요 멍!');
      expect(first(const Duration(days: 3)), '오래 기다렸어요. 보고 싶었어요 멍!');
    });

    test('단계가 오른 날·다음 단계 50개 이하·1,900개 이상', () {
      final up = pet(totalFed: foodPerStage * 2 + 3, fedToday: 5);
      expect(news(up).first, '저 한 단계 컸어요! 멍!');
      final near = pet(totalFed: foodPerStage * 3 - 50);
      expect(news(near), contains('조금만 더 먹으면 클 것 같아요 멍!'));
      expect(
        news(pet(totalFed: foodPerStage * 3 - 51)),
        isNot(contains('조금만 더 먹으면 클 것 같아요 멍!')),
      );
      expect(news(pet(totalFed: 1900)), contains('곧 선물을 드릴 수 있어요 멍!'));
    });

    test('연속 출석 7일·30일, 오늘 할 일 0/4·3/4', () {
      expect(news(pet(), streak: 7).first, '일주일 내내 와 줬네요 멍!');
      expect(news(pet(), streak: 30).first, '한 달이나 함께했어요 멍!');
      expect(news(pet(), tasks: 0), contains('오늘은 뭐 하고 놀까요? 멍!'));
      expect(news(pet(), tasks: 3), contains('오늘 상자까지 한 칸 남았어요 멍!'));
    });

    test('밥 시간·시간대·주말', () {
      final breakfast = DateTime(2026, 12, 9, 8);
      final fed = pet(lastFedAt: breakfast.subtract(const Duration(hours: 1)));
      expect(news(fed, now: breakfast), contains('지금 아침밥 시간이에요 멍!'));
      expect(
        news(
          pet(lastFedAt: breakfast, meals: {Meal.breakfast}),
          now: breakfast,
        ),
        isNot(contains('지금 아침밥 시간이에요 멍!')),
      );
      final ten = DateTime(2026, 12, 9, 10, 30);
      expect(news(pet(lastFedAt: ten), now: ten), contains('곧 점심시간이에요 멍!'));
      final night = DateTime(2026, 12, 9, 22);
      expect(
        news(pet(lastFedAt: night), now: night),
        contains('졸려요, 내일 봐요 멍!'),
      );
      final saturday = DateTime(2026, 12, 12, 14);
      expect(
        news(pet(lastFedAt: saturday), now: saturday),
        contains('주말이라 느긋해요 멍!'),
      );
    });

    test('같은 날 보여 준 문구는 다시 나오지 않고, 맞는 동안은 바뀌지 않는다', () {
      final c = ['a', 'b', 'c'];
      expect(pickPetNews(c, const PetNewsLog(), wed), 'a');
      final shownA = PetNewsLog(day: wed, current: 'a', shown: const {'a'});
      // 지금 문구가 아직 맞으면 그대로
      expect(pickPetNews(c, shownA, wed), 'a');
      // 지금 문구가 안 맞게 되면 안 본 것 중 첫 번째
      final shownAb = PetNewsLog(
        day: wed,
        current: 'x',
        shown: const {'a', 'b'},
      );
      expect(pickPetNews(c, shownAb, wed), 'c');
      // 다음 날이면 처음부터
      expect(pickPetNews(c, shownAb, wed.add(const Duration(days: 1))), 'a');
    });
  });

  group('밥 시간 대사', () {
    test('끼니 대사는 하루 안에서 같고 날마다 바뀐다', () {
      final a = mealFedLine(Meal.lunch, DateTime(2026, 12, 9, 12));
      expect(a, mealFedLine(Meal.lunch, DateTime(2026, 12, 9, 13)));
      expect(a, isNot(mealFedLine(Meal.lunch, DateTime(2026, 12, 10, 12))));
      expect(mealFedLines[Meal.lunch], contains(a));
    });

    test('놓친 끼니 뒤 처음 먹을 때만 놓친 끼니 대사', () {
      final at15 = DateTime(2026, 12, 9, 15);
      // 점심(11~14시)을 안 먹고 아침 9시에 마지막으로 먹었다
      final before = pet(
        lastFedAt: DateTime(2026, 12, 9, 9),
        meals: {Meal.breakfast},
      );
      expect(missedMealOnFeed(before, at15), Meal.lunch);
      // 점심이 끝난 뒤 이미 한 번 먹었으면 다시 말하지 않는다
      final again = pet(lastFedAt: DateTime(2026, 12, 9, 14, 30));
      expect(missedMealOnFeed(again, at15), isNull);
      // 점심을 먹었으면 놓친 게 아니다
      final ate = pet(
        lastFedAt: DateTime(2026, 12, 9, 12),
        meals: {Meal.lunch},
      );
      expect(missedMealOnFeed(ate, at15), isNull);
      // 아직 아침 시간 전이면 놓친 끼니가 없다
      expect(missedMealOnFeed(before, DateTime(2026, 12, 9, 6)), isNull);
    });
  });

  test('펫 그림 파일 이름은 확정안 규격', () {
    expect(petArtPath(PetSpecies.cat, stage: 3), 'assets/pets/pet_cat_3.png');
    expect(
      petArtPath(PetSpecies.duck, welcome: true),
      'assets/pets/pet_duck_welcome.png',
    );
  });
}
