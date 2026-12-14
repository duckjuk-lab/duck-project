import 'package:duck_app/features/quiz/application/quiz.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('건강·안전 정보가 담긴 퀴즈는 출처를 함께 보여 준다', () {
    // 반려동물 건강 상식은 틀리면 해가 될 수 있어 출처를 단다
    expect(sampleQuizzes[QuizKind.brand]!.source, isNotNull);
  });
}
