import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/quiz/application/quiz_series.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('연속 정답과 가장 긴 연속 정답', () {
    const p = SeriesProgress(results: [true, true, false, true]);
    expect((p.streak, p.bestStreak, p.solved), (1, 2, 4));
  });

  test('하루 1문제씩, 같은 날 두 번 풀 수 없다', () {
    var now = DateTime(2026, 12, 18, 10);
    final container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(() => now)],
    );
    addTearDown(container.dispose);
    final id = dogBasicsSeries.id;
    final c = container.read(quizSeriesProvider(id).notifier);

    // 예시: 어제까지 2문제 → 오늘 3번째 문제 (정답은 3번 발바닥)
    expect(c.canSolve(now), isTrue);
    expect(c.answer(2), isTrue);
    expect(container.read(quizSeriesProvider(id)).streak, 3);
    expect(c.canSolve(now), isFalse);
    expect(c.answer(0), isFalse);
    expect(container.read(quizSeriesProvider(id)).solved, 3);

    now = DateTime(2026, 12, 19, 9);
    expect(c.canSolve(now), isTrue);
  });

  test('시리즈마다 문제는 10개이고 정답 번호가 보기 안에 있다', () {
    // 서버 answer_series_question 의 시리즈별 문제 수와 같아야 한다
    expect(
      {for (final s in quizSeriesList) s.id: s.questions.length},
      {'dog-basics': 10, 'cat-basics': 10},
    );
    for (final s in quizSeriesList) {
      for (final q in s.questions) {
        expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation.length, lessThanOrEqualTo(60), reason: q.question);
      }
    }
  });
}
