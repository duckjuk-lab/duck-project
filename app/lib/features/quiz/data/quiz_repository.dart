import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../../rewards/application/reward_rules.dart';
import '../application/quiz.dart';

/// 서버 채점 결과. 정답·해설은 맞혔거나 기회를 다 썼을 때만 온다.
class QuizVerdict {
  const QuizVerdict({
    required this.correct,
    this.answerIndex,
    this.explanation,
  });

  factory QuizVerdict.fromJson(Map<String, dynamic> j) => QuizVerdict(
    correct: j['correct'] as bool? ?? false,
    answerIndex: (j['answer_index'] as num?)?.toInt(),
    explanation: j['explanation'] as String?,
  );

  final bool correct;
  final int? answerIndex;
  final String? explanation;
}

/// 오늘의 퀴즈·브랜드 퀴즈 (문제·정답은 서버에만 있다)
class QuizRepository {
  QuizRepository(this._client);

  final SupabaseClient _client;

  /// 오늘 문제. 정답은 모른다([Quiz.answerIndex] -1). 서버에 문제가 없으면 null.
  Future<Quiz?> today(QuizKind kind) async {
    final j = await _client.rpc<Map<String, dynamic>?>(
      'today_quiz',
      params: {'p_kind': kind.name},
    );
    if (j == null) return null;
    return Quiz(
      kind: kind,
      category: j['category'] as String,
      question: j['question'] as String,
      options: [for (final o in j['options'] as List) o as String],
      answerIndex: Quiz.unknownAnswer,
      explanation: '',
      rewardPoints: quizPoints,
      source: j['source'] as String?,
      health: j['health'] as bool? ?? false,
    );
  }

  Future<QuizVerdict> submit(QuizKind kind, int choice) async =>
      QuizVerdict.fromJson(
        await _client.rpc<Map<String, dynamic>>(
          'submit_quiz',
          params: {'p_kind': kind.name, 'p_choice': choice},
        ),
      );

  Future<QuizVerdict> reveal(QuizKind kind) async => QuizVerdict.fromJson(
    await _client.rpc<Map<String, dynamic>>(
      'reveal_quiz',
      params: {'p_kind': kind.name},
    ),
  );
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final quizRepositoryProvider = Provider<QuizRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return QuizRepository(Supabase.instance.client);
});
