import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';

/// 탈퇴 이유 (고르지 않아도 된다). DB `withdrawal_reasons.reason` 과 같다.
enum WithdrawReason {
  fewPoints('few_points', '포인트가 잘 안 모여요'),
  hardExchange('hard_exchange', '교환이 어려워요'),
  tooManyAds('too_many_ads', '광고가 너무 많아요'),
  boringPet('boring_pet', '펫 키우기가 재미없어요'),
  otherApp('other_app', '다른 앱을 쓰려고요'),
  etc('etc', '기타');

  const WithdrawReason(this.db, this.label);
  final String db;
  final String label;
}

/// 탈퇴 (DB RPC `withdraw`): 로그인 계정과 개인 정보를 지우고, 이유는 통계로만 남긴다
class WithdrawalRepository {
  WithdrawalRepository(this._client);

  final SupabaseClient _client;

  Future<void> withdraw(WithdrawReason? reason) =>
      _client.rpc<void>('withdraw', params: {'p_reason': reason?.db});
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final withdrawalRepositoryProvider = Provider<WithdrawalRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return WithdrawalRepository(Supabase.instance.client);
});
