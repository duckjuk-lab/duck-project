import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';

enum ClaimStatus { claimed, alreadyClaimed }

class ClaimResult {
  const ClaimResult({
    required this.status,
    required this.periodKey,
    this.currency,
    this.amount,
    this.balance,
  });

  factory ClaimResult.fromJson(Map<String, dynamic> json) {
    return ClaimResult(
      status: switch (json['status']) {
        'claimed' => ClaimStatus.claimed,
        'already_claimed' => ClaimStatus.alreadyClaimed,
        final other => throw FormatException('unknown claim status: $other'),
      },
      periodKey: json['period_key'] as String,
      currency: json['currency'] as String?,
      amount: (json['amount'] as num?)?.toInt(),
      balance: (json['balance'] as num?)?.toInt(),
    );
  }

  final ClaimStatus status;
  final String periodKey;
  final String? currency;
  final int? amount;
  final int? balance;
}

/// 미션 보상 요청.
///
/// 클라이언트는 미션 ID만 보낸다. 지급액·날짜(KST 기준 period)·중복 여부는
/// 서버 RPC `claim_mission` 이 결정한다.
class MissionsRepository {
  MissionsRepository(this._client);

  final SupabaseClient _client;

  Future<ClaimResult> claim(String missionId) async {
    final result = await _client.rpc<Map<String, dynamic>>(
      'claim_mission',
      params: {'p_mission_id': missionId},
    );
    return ClaimResult.fromJson(result);
  }
}

final missionsRepositoryProvider = Provider<MissionsRepository>(
  (ref) => MissionsRepository(ref.watch(supabaseClientProvider)),
);
