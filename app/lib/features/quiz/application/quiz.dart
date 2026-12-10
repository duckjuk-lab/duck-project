import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../rewards/application/reward_rules.dart';
import '../../rewards/application/wallet.dart';

enum QuizKind { daily, brand }

class Quiz {
  const Quiz({
    required this.kind,
    required this.category,
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanation,
    required this.rewardPoints,
  });

  final QuizKind kind;
  final String category;
  final String question;
  final List<String> options;
  final int answerIndex;
  final String explanation;
  final int rewardPoints;
}

/// 시안 예시 문제
const sampleQuizzes = {
  QuizKind.daily: Quiz(
    kind: QuizKind.daily,
    category: '경제 상식',
    question: '우리나라 기준금리를\n정하는 곳은?',
    options: ['기획재정부', '한국은행', '금융위원회'],
    answerIndex: 1,
    explanation: '한국은행 금융통화위원회가 1년에 8번 기준금리를 정해요.',
    rewardPoints: quizPoints,
  ),
  QuizKind.brand: Quiz(
    kind: QuizKind.brand,
    category: '브랜드 퀴즈',
    question: '강아지에게 주면\n안 되는 과일은?',
    options: ['사과', '포도', '블루베리'],
    answerIndex: 1,
    explanation: '포도는 소량만 먹어도 강아지 신장에 해로울 수 있어요.',
    rewardPoints: quizPoints,
  ),
};

class QuizState {
  const QuizState({this.selected, this.retried = false, this.rewarded = false});

  final int? selected;

  /// 광고 보고 다시 풀기를 이미 썼는지
  final bool retried;
  final bool rewarded;
}

class QuizController extends Notifier<QuizState> {
  QuizController(this.kind);

  final QuizKind kind;

  @override
  QuizState build() => const QuizState();

  Quiz get quiz => sampleQuizzes[kind]!;

  void answer(int index) {
    if (state.selected != null) return;
    final correct = index == quiz.answerIndex;
    state = QuizState(
      selected: index,
      retried: state.retried,
      rewarded: correct,
    );
    if (correct) {
      ref
          .read(walletProvider.notifier)
          .earn(
            points: quiz.rewardPoints,
            food: quizFood,
            title: kind == QuizKind.daily ? '오늘의 퀴즈' : '브랜드 퀴즈',
          );
    }
  }

  /// 광고 보고 다시 풀기 (한 번만)
  void retry() {
    if (state.retried) return;
    state = const QuizState(retried: true);
  }
}

final quizProvider =
    NotifierProvider.family<QuizController, QuizState, QuizKind>(
      QuizController.new,
    );
