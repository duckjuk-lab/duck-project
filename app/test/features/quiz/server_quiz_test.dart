import 'package:duck_app/core/clock.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/core/storage/day_store.dart';
import 'package:duck_app/core/storage/local_store.dart';
import 'package:duck_app/features/quiz/application/quiz.dart';
import 'package:duck_app/features/quiz/data/quiz_repository.dart';
import 'package:duck_app/features/rewards/application/reward_rules.dart';
import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:duck_app/features/rewards/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeWalletRepo implements WalletRepository {
  int points = 0;
  final claims = <FoodKind>[];

  @override
  Future<WalletSnapshot> load(DateTime now) async => WalletSnapshot(
    points: points,
    pointsToday: points,
    food: 0,
    foodToday: 0,
    history: const [],
  );

  @override
  Future<int> claimFood(FoodKind kind) async {
    claims.add(kind);
    return 0;
  }

  @override
  Future<int> feedPet(int count, String requestId) async => 0;
}

/// 서버 퀴즈 대신: 정답은 여기만 안다 (2번 보기)
class _FakeQuizRepo implements QuizRepository {
  _FakeQuizRepo(this.wallet);

  final _FakeWalletRepo wallet;
  static const _answer = 1;
  int attempts = 0;

  @override
  Future<Quiz?> today(QuizKind kind) async => const Quiz(
    kind: QuizKind.daily,
    category: '상식',
    question: '서버 문제',
    options: ['가', '나', '다'],
    answerIndex: Quiz.unknownAnswer,
    explanation: '',
    rewardPoints: quizPoints,
  );

  @override
  Future<QuizVerdict> submit(QuizKind kind, int choice) async {
    attempts++;
    final correct = choice == _answer;
    if (correct) wallet.points += quizPoints;
    return correct || attempts >= 2
        ? QuizVerdict(
            correct: correct,
            answerIndex: _answer,
            explanation: '서버 해설',
          )
        : QuizVerdict(correct: correct);
  }

  @override
  Future<QuizVerdict> reveal(QuizKind kind) async => const QuizVerdict(
    correct: false,
    answerIndex: _answer,
    explanation: '서버 해설',
  );
}

void main() {
  final now = DateTime(2026, 12, 18, 9);

  Future<(ProviderContainer, _FakeWalletRepo)> make({DayStore? day}) async {
    final wallet = _FakeWalletRepo();
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        walletRepositoryProvider.overrideWithValue(wallet),
        quizRepositoryProvider.overrideWithValue(_FakeQuizRepo(wallet)),
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
        dayStoreProvider.overrideWithValue(day ?? MemoryDayStore()),
        sessionStoreProvider.overrideWithValue(
          MemorySessionStore(
            const SessionState(loggedIn: true, onboarded: true),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.listen(quizProvider(QuizKind.daily), (_, _) {});
    await c.read(todayQuizProvider(QuizKind.daily).future);
    return (c, wallet);
  }

  test('서버 문제는 채점 전에 정답을 모른다', () async {
    final (c, _) = await make();
    final quiz = c.read(quizProvider(QuizKind.daily).notifier).quiz;
    expect(quiz.question, '서버 문제');
    expect(quiz.answerIndex, Quiz.unknownAnswer);
  });

  test('맞히면 서버가 준 포인트를 보이고 이 기기에 따로 쌓지 않는다', () async {
    final (c, wallet) = await make();
    final quiz = c.read(quizProvider(QuizKind.daily).notifier);
    await quiz.answer(1);
    await pumpEventQueue();

    expect(c.read(quizProvider(QuizKind.daily)).rewarded, isTrue);
    expect(quiz.quiz.answerIndex, 1);
    expect(quiz.quiz.explanation, '서버 해설');
    expect(c.read(walletProvider).points, quizPoints);
    expect(c.read(walletProvider.notifier).pendingEarned, 0);
    // 먹이도 서버가 채점하면서 줬다
    expect(wallet.claims, isEmpty);
  });

  test('틀리면 정답을 숨기고, 정답 보기를 고르면 서버에 받는다', () async {
    final day = MemoryDayStore();
    final (c, _) = await make(day: day);
    final quiz = c.read(quizProvider(QuizKind.daily).notifier);
    await quiz.answer(0);
    expect(c.read(quizProvider(QuizKind.daily)).showAnswer, isFalse);
    expect(quiz.quiz.answerIndex, Quiz.unknownAnswer);

    await quiz.reveal();
    expect(c.read(quizProvider(QuizKind.daily)).showAnswer, isTrue);
    expect(quiz.quiz.answerIndex, 1);

    // 다시 켜도 정답·해설이 남는다
    final (again, _) = await make(day: day);
    final kept = again.read(quizProvider(QuizKind.daily).notifier).quiz;
    expect(kept.answerIndex, 1);
    expect(kept.explanation, '서버 해설');
  });
}
