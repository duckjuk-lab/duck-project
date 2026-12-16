import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';

/// DB `feature_waitlist.feature` 값: 쇼핑 적립
const shoppingCashbackFeature = 'shopping_cashback';

/// "되면 알려주세요" 신청 (기획서 3-3). 누른 사람 수는 운영자가 서버에서 센다.
class WaitlistRepository {
  WaitlistRepository(this._client);

  final SupabaseClient _client;

  /// 이미 신청했는지 (RLS 가 자기 신청만 보여 준다)
  Future<bool> joined(String feature) async {
    final rows = await _client
        .from('feature_waitlist')
        .select('feature')
        .eq('feature', feature);
    return rows.isNotEmpty;
  }

  /// 신청. 이미 했으면 그대로 둔다.
  Future<void> join(String feature) async {
    final user = await _client.from('users').select('id').single();
    await _client
        .from('feature_waitlist')
        .upsert(
          {'user_id': user['id'], 'feature': feature},
          onConflict: 'user_id,feature',
          ignoreDuplicates: true,
        );
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final waitlistRepositoryProvider = Provider<WaitlistRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return WaitlistRepository(Supabase.instance.client);
});
