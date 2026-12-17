import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/quiz_series.dart';

/// 퀴즈 시리즈 진행 서버 저장 (`quiz_series_progress`, RPC `answer_series_question`)
class QuizSeriesRepository {
  QuizSeriesRepository(this._client);

  final SupabaseClient _client;

  Future<SeriesProgress> fetch(String seriesId) async {
    final row = await _client
        .from('quiz_series_progress')
        .select('results, last_answered_on')
        .eq('series_id', seriesId)
        .maybeSingle();
    return row == null ? const SeriesProgress() : seriesProgressFromRow(row);
  }

  Future<void> answer(String seriesId, {required bool correct}) =>
      _client.rpc<void>(
        'answer_series_question',
        params: {'p_series': seriesId, 'p_correct': correct},
      );
}

SeriesProgress seriesProgressFromRow(Map<String, dynamic> row) {
  final on = row['last_answered_on'] as String?;
  return SeriesProgress(
    results: [for (final r in row['results'] as List<dynamic>) r as bool],
    lastAnsweredOn: on == null ? null : DateTime.parse(on),
  );
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final quizSeriesRepositoryProvider = Provider<QuizSeriesRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return QuizSeriesRepository(Supabase.instance.client);
});

/// 서버에 남은 시리즈 진행
final remoteSeriesProgressProvider =
    FutureProvider.family<SeriesProgress?, String>((ref, id) async {
      return ref.watch(quizSeriesRepositoryProvider)?.fetch(id);
    });
