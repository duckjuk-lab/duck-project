import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/env.dart';
import '../../../core/session/session.dart';
import '../../../core/supabase/supabase_providers.dart';

/// 서버 교환 한 건 (`redemptions`)
class RedemptionRecord {
  const RedemptionRecord({
    required this.id,
    required this.appId,
    required this.status,
    required this.createdAt,
    this.providerRef,
  });

  /// 상품이 앱 상품이 아니면(운영 테스트 상품 등) null
  static RedemptionRecord? fromRow(Map<String, dynamic> row) {
    final product = row['reward_products'] as Map<String, dynamic>?;
    final appId = product?['app_id'] as String?;
    if (appId == null) return null;
    return RedemptionRecord(
      id: row['id'] as String,
      appId: appId,
      status: row['status'] as String,
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      providerRef: row['provider_ref'] as String?,
    );
  }

  final String id;

  /// 앱 상품 id (catalog.dart)
  final String appId;

  /// reserved · requested · unknown: 발송 준비 중 / succeeded: 발급 / failed: 포인트 돌려줌
  final String status;
  final DateTime createdAt;

  /// 공급사 발급 번호 (발급되면)
  final String? providerRef;
}

/// 교환 요청.
///
/// 사용자가 "교환" 버튼을 누를 때 [newIdempotencyKey] 로 키를 한 번 만들고,
/// 네트워크 재시도 시에는 같은 키를 다시 보낸다. 서버는 같은 키에 같은 결과를 돌려준다.
class RedemptionRepository {
  RedemptionRepository(this._client);

  final SupabaseClient _client;

  /// 내 교환 기록은 최근 이만큼만 읽는다
  static const historyLimit = 50;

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

  /// 앱 상품 id 로 교환. 서버 교환 id 를 돌려준다.
  Future<String> requestByAppId(String appId, String idempotencyKey) async {
    final row = await _client
        .from('reward_products')
        .select('id')
        .eq('app_id', appId)
        .maybeSingle();
    if (row == null) throw StateError('product_not_available');
    return request(
      productId: row['id'] as String,
      idempotencyKey: idempotencyKey,
    );
  }

  /// 내 교환 기록 (최근 것이 앞)
  Future<List<RedemptionRecord>> mine() async {
    final rows = await _client
        .from('redemptions')
        .select('id, status, provider_ref, created_at, reward_products(app_id)')
        .order('created_at', ascending: false)
        .limit(historyLimit);
    return [for (final r in rows) ?RedemptionRecord.fromRow(r)];
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final redemptionRepositoryProvider = Provider<RedemptionRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return RedemptionRepository(ref.watch(supabaseClientProvider));
});

/// 내 교환 기록. 로그인이 바뀌면 다시 읽는다.
final remoteRedemptionsProvider = FutureProvider<List<RedemptionRecord>>((
  ref,
) async {
  final repo = ref.watch(redemptionRepositoryProvider);
  final loggedIn = ref.watch(sessionProvider.select((s) => s.loggedIn));
  if (repo == null || !loggedIn) return const [];
  return repo.mine();
});
