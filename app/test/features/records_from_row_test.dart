import 'package:duck_app/features/pet/data/affection_repository.dart';
import 'package:duck_app/features/quiz/data/quiz_series_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('서버 애정도 줄을 읽는다', () {
    final a = affectionFromRow({
      'points': 31,
      'plays_today': 2,
      'played_on': '2026-12-19',
    });
    expect(a.points, 31);
    expect(a.title, '단짝');
    expect(a.playsLeft(DateTime(2026, 12, 19, 22)), 3);
    expect(a.playsLeft(DateTime(2026, 12, 20, 8)), 5);
  });

  test('서버 퀴즈 시리즈 줄을 읽는다', () {
    final p = seriesProgressFromRow({
      'results': [true, false, true, true],
      'last_answered_on': '2026-12-19',
    });
    expect(p.solved, 4);
    expect(p.streak, 2);
    expect(p.solvedOn(DateTime(2026, 12, 19, 9)), isTrue);
    expect(
      seriesProgressFromRow({'results': [], 'last_answered_on': null}).solved,
      0,
    );
  });
}
