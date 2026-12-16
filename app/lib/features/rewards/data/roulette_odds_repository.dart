import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/roulette.dart';

/// DB `odds` jsonb → 확률 목록
List<RouletteOdd> rouletteOddsFromJson(List<dynamic> json) => [
  for (final o in json.cast<Map<String, dynamic>>())
    (
      points: (o['points'] as num).toInt(),
      percent: (o['percent'] as num).toInt(),
    ),
];

/// 확률 예약 표 → 지금 확률 + 다음 변경. 줄이 없으면 앱 기본 확률.
RouletteOddsState rouletteOddsFromRows(
  List<Map<String, dynamic>> rows,
  DateTime now,
) {
  final sorted = [
    for (final r in rows)
      (
        from: DateTime.parse(r['effective_from'] as String).toLocal(),
        odds: rouletteOddsFromJson(r['odds'] as List<dynamic>),
      ),
  ]..sort((a, b) => a.from.compareTo(b.from));
  final applied = sorted.where((r) => !r.from.isAfter(now)).toList();
  final next = sorted.where((r) => r.from.isAfter(now)).firstOrNull;
  return RouletteOddsState(
    odds: applied.isEmpty ? rouletteOdds : applied.last.odds,
    upcoming: next == null
        ? null
        : RouletteOddsChange(from: next.from, odds: next.odds),
  );
}

/// 룰렛 확률 예약 표 (DB `roulette_odds_schedule`). 바꾸는 건 운영자만, 3일 전부터.
class RouletteOddsRepository {
  RouletteOddsRepository(this._client);

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> fetchRows() => _client
      .from('roulette_odds_schedule')
      .select('effective_from, odds')
      .order('effective_from', ascending: false)
      .limit(10);
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final rouletteOddsRepositoryProvider = Provider<RouletteOddsRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return RouletteOddsRepository(Supabase.instance.client);
});

/// 서버의 확률 예약 표. 서버가 없으면 null
final remoteRouletteOddsRowsProvider =
    FutureProvider<List<Map<String, dynamic>>?>((ref) async {
      final repo = ref.watch(rouletteOddsRepositoryProvider);
      return repo?.fetchRows();
    });
