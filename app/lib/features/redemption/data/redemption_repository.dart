import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/supabase/supabase_providers.dart';

/// 교환 요청.
///
/// 사용자가 "교환" 버튼을 누를 때 [newIdempotencyKey] 로 키를 한 번 만들고,
/// 네트워크 재시도 시에는 같은 키를 다시 보낸다. 서버는 같은 키에 같은 결과를 돌려준다.
class RedemptionRepository {
  RedemptionRepository(this._client);

  final SupabaseClient _client;

  static String newIdempotencyKey() => const Uuid().v4();

  Future<String> request({
    required String productId,
    required String idempotencyKey,
  }) async {
    final result = await _client.rpc<Map<String, dynamic>>(
      'request_redemption',
      params: {'p_product_id': productId, 'p_idempotency_key': idempotencyKey},
    );
    return result['redemption_id'] as String;
  }
}

final redemptionRepositoryProvider = Provider<RedemptionRepository>(
  (ref) => RedemptionRepository(ref.watch(supabaseClientProvider)),
);
