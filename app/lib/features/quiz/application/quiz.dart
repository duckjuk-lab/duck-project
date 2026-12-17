import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../rewards/application/reward_rules.dart';
import '../../rewards/application/wallet.dart';
import '../../../core/clock.dart';
import '../../../core/storage/day_store.dart';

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
    this.source,
    this.health = false,
  });

  final QuizKind kind;
  final String category;
  final String question;
  final List<String> options;
  final int answerIndex;

  /// 60자 안의 해설. 틀려도 정답을 확인한 뒤에는 보여 준다.
  final String explanation;
  final int rewardPoints;

  /// 건강·의학 내용의 출처 (예: '농림축산식품부'). 있으면 해설 아래에 작게.
  final String? source;

  /// 건강·의학 문제인지 (먹으면 안 되는 음식, 질병, 약 등)
  final bool health;

  /// 낼 수 있는지: 건강 문제는 출처가 있어야 한다 (기획서 3-8 확정)
  bool get servable => !health || (source?.trim().isNotEmpty ?? false);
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
    source: 'ASPCA 반려동물 독성 정보',
    health: true,
  ),
};

class QuizState {
  const QuizState({
    this.selected,
    this.retried = false,
    this.rewarded = false,
    this.revealed = false,
    this.helpful = false,
  });

  final int? selected;

  /// 광고 보고 다시 풀기를 이미 썼는지
  final bool retried;
  final bool rewarded;

  /// 틀린 뒤 정답을 보기로 했는지. 보면 다시 풀기는 할 수 없다.
  final bool revealed;

  /// "이 퀴즈 유익했어요"를 눌렀는지 (문제 품질 데이터)
  final bool helpful;

  bool get answered => selected != null;

  /// 기기에 남길 한 줄: `선택,다시,맞힘,정답봄,유익`
  String encode() => [
    selected ?? -1,
    for (final b in [retried, rewarded, revealed, helpful]) b ? 1 : 0,
  ].join(',');

  factory QuizState.decode(String s) {
    final p = s.split(',').map(int.tryParse).toList();
    if (p.length != 5 || p.contains(null)) return const QuizState();
    return QuizState(
      selected: p[0]! < 0 ? null : p[0],
      retried: p[1] == 1,
      rewarded: p[2] == 1,
      revealed: p[3] == 1,
      helpful: p[4] == 1,
    );
  }

  /// 정답과 해설을 보여 줄지: 맞혔거나, 틀린 뒤 다시 풀기를 썼거나 정답 보기를 골랐을 때.
  /// 다시 풀기 기회가 남은 동안에는 정답을 숨긴다.
  bool get showAnswer => answered && (rewarded || retried || revealed);

  QuizState copyWith({bool? revealed, bool? helpful}) => QuizState(
    selected: selected,
    retried: retried,
    rewarded: rewarded,
    revealed: revealed ?? this.revealed,
    helpful: helpful ?? this.helpful,
  );
}

class QuizController extends Notifier<QuizState> {
  QuizController(this.kind);

  final QuizKind kind;

  /// 같은 날 다시 켜면 이어진다 (다시 풀어 포인트를 또 받지 않게)
  @override
  QuizState build() {
    final saved = ref
        .read(dayStoreProvider)
        .read(_key, ref.read(clockProvider)());
    return saved == null ? const QuizState() : QuizState.decode(saved);
  }

  String get _key => 'quiz.${kind.name}';

  @override
  set state(QuizState value) {
    super.state = value;
    ref
        .read(dayStoreProvider)
        .write(_key, value.encode(), ref.read(clockProvider)());
  }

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
            title: PointTitle.quiz,
            detail: kind == QuizKind.daily ? '오늘의 퀴즈' : '브랜드 퀴즈',
            foodKind: FoodKind.quiz,
          );
    }
  }

  /// 광고 보고 다시 풀기 (한 번만, 정답을 보기 전까지만)
  void retry() {
    if (state.retried || state.revealed) return;
    state = const QuizState(retried: true);
  }

  /// 다시 풀지 않고 정답과 해설 보기
  void reveal() {
    if (!state.answered || state.rewarded) return;
    state = state.copyWith(revealed: true);
  }

  void toggleHelpful() {
    if (!state.showAnswer) return;
    state = state.copyWith(helpful: !state.helpful);
  }
}

final quizProvider =
    NotifierProvider.family<QuizController, QuizState, QuizKind>(
      QuizController.new,
    );
