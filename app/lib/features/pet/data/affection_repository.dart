import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/affection.dart';

/// 애정도 서버 저장 (`pet_affection`, RPC `play_with_pet`·`reset_affection`)
class AffectionRepository {
  AffectionRepository(this._client);

  final SupabaseClient _client;

  Future<AffectionState> fetch() async {
    final row = await _client
        .from('pet_affection')
        .select('points, plays_today, played_on')
        .maybeSingle();
    return row == null ? const AffectionState() : affectionFromRow(row);
  }

  /// 서버가 센 결과. 오늘 횟수를 다 썼으면 서버가 거절한다.
  Future<AffectionState> play() async {
    final rows = await _client.rpc<List<dynamic>>('play_with_pet');
    return affectionFromRow(rows.first as Map<String, dynamic>);
  }

  Future<void> reset() => _client.rpc<void>('reset_affection');
}

AffectionState affectionFromRow(Map<String, dynamic> row) {
  final on = row['played_on'] as String?;
  return AffectionState(
    points: (row['points'] as num).toInt(),
    playsToday: (row['plays_today'] as num).toInt(),
    playedOn: on == null ? null : DateTime.parse(on),
  );
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final affectionRepositoryProvider = Provider<AffectionRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return AffectionRepository(Supabase.instance.client);
});

/// 서버에 남은 애정도
final remoteAffectionProvider = FutureProvider<AffectionState?>((ref) async {
  return ref.watch(affectionRepositoryProvider)?.fetch();
});
