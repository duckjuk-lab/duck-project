import 'package:duck_app/features/quiz/application/quiz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ProviderContainer container;
  setUp(() => container = ProviderContainer());
  tearDown(() => container.dispose());

  QuizController quiz() =>
      container.read(quizProvider(QuizKind.daily).notifier);
  QuizState state() => container.read(quizProvider(QuizKind.daily));

  test('틀린 뒤 다시 풀기 기회가 남은 동안은 정답을 숨긴다', () {
    quiz().answer(0);
    expect(state().showAnswer, isFalse);
  });

  test('정답 보기를 고르면 정답이 보이고 다시 풀기는 할 수 없다', () {
    quiz()
      ..answer(0)
      ..reveal()
      ..retry();
    expect(state().showAnswer, isTrue);
    expect(state().retried, isFalse);
    expect(state().selected, 0);
  });

  test('다시 풀어도 틀리면 정답을 보여 준다', () {
    quiz()
      ..answer(0)
      ..retry();
    expect(state().answered, isFalse);
    quiz().answer(2);
    expect(state().showAnswer, isTrue);
  });

  test('유익했어요는 정답을 본 뒤에만 누를 수 있다', () {
    quiz()
      ..answer(0)
      ..toggleHelpful();
    expect(state().helpful, isFalse);
    quiz()
      ..reveal()
      ..toggleHelpful();
    expect(state().helpful, isTrue);
  });
}
