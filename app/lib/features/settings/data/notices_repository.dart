import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../presentation/notices_screen.dart';

/// DB `notices.kind` 값 → 공지 종류
NoticeKind noticeKindOf(String value) => switch (value) {
  'event' => NoticeKind.event,
  'update' => NoticeKind.update,
  'odds_change' => NoticeKind.oddsChange,
  _ => NoticeKind.info,
};

/// DB 한 줄 → 공지
Notice noticeFromRow(Map<String, dynamic> row) => Notice(
  noticeKindOf(row['kind'] as String),
  row['title'] as String,
  DateTime.parse(row['published_at'] as String).toLocal(),
  row['body'] as String,
);

/// 공지 (DB `notices`). 운영자가 SQL Editor 에서 올리고, 올린 시각이 지난 것만 보인다(RLS).
class NoticesRepository {
  NoticesRepository(this._client);

  final SupabaseClient _client;

  Future<List<Notice>> fetch() async {
    final rows = await _client
        .from('notices')
        .select('kind, title, body, published_at')
        .order('published_at', ascending: false)
        .limit(50);
    return rows.map(noticeFromRow).toList();
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final noticesRepositoryProvider = Provider<NoticesRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return NoticesRepository(Supabase.instance.client);
});

/// 서버 공지. 서버가 없으면 null
final remoteNoticesProvider = FutureProvider<List<Notice>?>((ref) async {
  final repo = ref.watch(noticesRepositoryProvider);
  return repo?.fetch();
});
