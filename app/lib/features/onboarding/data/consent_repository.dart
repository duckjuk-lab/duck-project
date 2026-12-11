import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/onboarding.dart';

/// 약관 문서 버전. 약관 내용이 바뀌면 올린다.
/// (바뀐 약관에 다시 동의받는 흐름은 아직 없다. 지금은 기록용)
const termsVersion = '2026-12';

/// DB `consents.consent_type` 값
String consentType(TermsItem item) => switch (item) {
  TermsItem.age => 'age_14',
  TermsItem.service => 'terms',
  TermsItem.privacy => 'privacy',
  TermsItem.adPersonalization => 'ad_personalization',
  TermsItem.benefitPush => 'marketing_push',
};

/// 저장할 동의 기록. 선택 항목도 동의하지 않았다는 기록을 남긴다.
List<Map<String, Object>> consentRows(String userId, Set<TermsItem> agreed) => [
  for (final item in TermsItem.values)
    {
      'user_id': userId,
      'consent_type': consentType(item),
      'version': termsVersion,
      'agreed': agreed.contains(item),
    },
];

/// 동의한 consent_type 목록에 필수 항목이 모두 있는지
bool hasAllRequired(Iterable<String> agreedTypes) {
  final types = agreedTypes.toSet();
  return TermsItem.values
      .where((t) => t.required)
      .every((t) => types.contains(consentType(t)));
}

/// 약관 동의 기록. 필수 항목 동의가 있으면 온보딩을 마친 회원으로 본다.
class ConsentRepository {
  ConsentRepository(this._client);

  final SupabaseClient _client;

  Future<void> save(Set<TermsItem> agreed) async {
    // RLS 가 자기 회원 행만 보여 주므로 한 줄만 나온다
    final user = await _client.from('users').select('id').single();
    await _client
        .from('consents')
        .insert(consentRows(user['id'] as String, agreed));
  }

  Future<bool> hasRequired() async {
    final rows = await _client
        .from('consents')
        .select('consent_type')
        .eq('agreed', true);
    return hasAllRequired(rows.map((r) => r['consent_type'] as String));
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final consentRepositoryProvider = Provider<ConsentRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return ConsentRepository(Supabase.instance.client);
});
