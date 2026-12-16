import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/inbox.dart';

/// DB `inbox_items.kind` 값 → 알림함 탭
InboxKind inboxKindOf(String value) => switch (value) {
  'pet' => InboxKind.pet,
  'reward' => InboxKind.reward,
  'exchange' => InboxKind.exchange,
  _ => InboxKind.notice,
};

/// DB 한 줄 → 알림
InboxItem inboxItemFromRow(Map<String, dynamic> row) => InboxItem(
  kind: inboxKindOf(row['kind'] as String),
  title: row['title'] as String,
  body: row['body'] as String,
  at: DateTime.parse(row['created_at'] as String).toLocal(),
  route: row['route'] as String?,
);

/// 알림함 (DB `inbox_items`). RLS 가 자기 알림 중 90일 안의 것만 보여 준다.
class InboxRepository {
  InboxRepository(this._client);

  final SupabaseClient _client;

  Future<List<InboxItem>> fetch() async {
    final rows = await _client
        .from('inbox_items')
        .select('kind, title, body, route, created_at')
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(inboxItemFromRow).toList();
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final inboxRepositoryProvider = Provider<InboxRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return InboxRepository(Supabase.instance.client);
});

/// 서버 알림함. 서버가 없으면 null. 알림함을 열 때마다 새로 읽는다.
final remoteInboxProvider = FutureProvider.autoDispose<List<InboxItem>?>((
  ref,
) async {
  final repo = ref.watch(inboxRepositoryProvider);
  return repo?.fetch();
});
