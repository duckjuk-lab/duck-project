import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../../rewards/application/wallet.dart';

/// 서버 없이 볼 때의 예시 "모은 포인트" (잔액 12,480P + 교환에 쓴 5,200P)
const sampleEarnedPoints = 17680;

/// 지금까지 모은 포인트 (DB RPC `my_earned_points`, 교환 취소 환불은 빼고)
/// + 광고 검증 전이라 이 기기에만 있는 적립.
/// 서버가 없으면 예시 값. 서버에서 못 읽으면 null (`-`로 보인다).
final earnedPointsProvider = FutureProvider.autoDispose<int?>((ref) async {
  if (!Env.hasSupabase) return sampleEarnedPoints;
  // 포인트가 바뀌면 다시 센다
  ref.watch(walletProvider.select((w) => w.points));
  final onDevice = ref.read(walletProvider.notifier).pendingEarned;
  try {
    final total = await Supabase.instance.client.rpc<num>('my_earned_points');
    return total.toInt() + onDevice;
  } on Object {
    return null;
  }
});
