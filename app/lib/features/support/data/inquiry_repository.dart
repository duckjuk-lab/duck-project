import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';

/// 1:1 문의 저장 (DB `support_inquiries`). 답변은 운영자가 서버에서 쓴다.
class InquiryRepository {
  InquiryRepository(this._client);

  final SupabaseClient _client;

  /// [kind]: points · exchange · station · account · etc
  Future<void> send({required String kind, required String body}) async {
    final user = await _client.from('users').select('id').single();
    await _client.from('support_inquiries').insert({
      'user_id': user['id'],
      'kind': kind,
      'body': body.trim(),
    });
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final inquiryRepositoryProvider = Provider<InquiryRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return InquiryRepository(Supabase.instance.client);
});
