import 'package:duck_app/features/quiz/application/quiz.dart';
import 'package:duck_app/features/rewards/application/reward_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('건강·안전 정보가 담긴 퀴즈는 출처를 함께 보여 준다', () {
    // 반려동물 건강 상식은 틀리면 해가 될 수 있어 출처를 단다
    expect(sampleQuizzes[QuizKind.brand]!.source, isNotNull);
  });

  test('건강 문제는 출처가 있어야 낼 수 있다', () {
    const noSource = Quiz(
      kind: QuizKind.daily,
      category: '건강',
      question: 'q',
      options: ['a', 'b'],
      answerIndex: 0,
      explanation: 'e',
      rewardPoints: quizPoints,
      health: true,
    );
    expect(noSource.servable, isFalse);
    expect(
      const Quiz(
        kind: QuizKind.daily,
        category: '경제',
        question: 'q',
        options: ['a', 'b'],
        answerIndex: 0,
        explanation: 'e',
        rewardPoints: quizPoints,
      ).servable,
      isTrue,
    );
  });

  test('앱에 들어 있는 퀴즈는 모두 낼 수 있다 (건강 문제엔 출처)', () {
    for (final q in sampleQuizzes.values) {
      expect(q.servable, isTrue, reason: q.question);
      if (q.health) expect(q.source, isNotEmpty);
    }
  });
}
