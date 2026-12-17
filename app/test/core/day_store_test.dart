import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/storage/day_store.dart';
import 'package:duck_app/features/quiz/application/quiz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('같은 날만 읽고, 날이 바뀌면 비어 있다', () async {
    SharedPreferences.setMockInitialValues({});
    final store = PrefsDayStore(await SharedPreferences.getInstance());
    final today = DateTime(2026, 12, 18, 10);
    store.write('k', 'v', today);
    expect(store.read('k', DateTime(2026, 12, 18, 23)), 'v');
    expect(store.read('k', DateTime(2026, 12, 19, 0, 1)), isNull);
  });

  test('오늘의 퀴즈 답은 다시 켜도 남아서 또 풀 수 없다', () {
    final store = MemoryDayStore();
    final now = DateTime(2026, 12, 18, 10);
    ProviderContainer make() {
      final c = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          dayStoreProvider.overrideWithValue(store),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = make();
    final quiz = first.read(quizProvider(QuizKind.daily).notifier);
    quiz.answer(quiz.quiz.answerIndex);
    // 앱을 다시 켠다
    final again = make().read(quizProvider(QuizKind.daily));
    expect(again.answered, isTrue);
    expect(again.rewarded, isTrue);
  });

  test('퀴즈 상태 한 줄 저장·읽기', () {
    const s = QuizState(selected: 2, retried: true, revealed: true);
    final back = QuizState.decode(s.encode());
    expect(
      (back.selected, back.retried, back.rewarded, back.revealed),
      (2, true, false, true),
    );
    expect(QuizState.decode('엉망').answered, isFalse);
  });
}
