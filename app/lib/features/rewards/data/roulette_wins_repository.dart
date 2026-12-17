import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/reward_rules.dart';

/// 룰렛 최근 당첨 한 건 (누가 받았는지는 없다)
typedef RouletteWin = ({DateTime at, int points});

RouletteWin rouletteWinFromRow(Map<String, dynamic> row) => (
  at: DateTime.parse(row['won_at'] as String).toLocal(),
  points: (row['points'] as num).toInt(),
);

/// "n분 전" 같은 짧은 시간
String agoLabel(DateTime at, DateTime now) {
  final d = now.difference(at);
  if (d.inMinutes < 1) return '방금';
  if (d.inHours < 1) return '${d.inMinutes}분 전';
  if (d.inDays < 1) return '${d.inHours}시간 전';
  return '${d.inDays}일 전';
}

/// 룰렛 최근 큰 당첨 (DB RPC `recent_roulette_wins`, 실제 서버 기록만).
/// 서버가 없거나 못 읽으면 빈 목록 (지어낸 소식은 보이지 않는다).
final recentRouletteWinsProvider =
    FutureProvider.autoDispose<List<RouletteWin>>((ref) async {
      if (!Env.hasSupabase) return const [];
      try {
        final rows = await Supabase.instance.client.rpc<List<dynamic>>(
          'recent_roulette_wins',
          params: {'p_min_points': rouletteJackpot},
        );
        return [
          for (final r in rows) rouletteWinFromRow(r as Map<String, dynamic>),
        ];
      } on Object {
        return const [];
      }
    });
