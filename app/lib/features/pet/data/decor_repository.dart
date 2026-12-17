import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/decor.dart';

/// 서버에 남은 꾸미기와 오늘 상자 연속 기록 (`decor_inventory`)
class DecorRecord {
  const DecorRecord({
    this.decor = const DecorState(),
    this.boxStreak = 0,
    this.boxOpenedOn,
  });

  final DecorState decor;
  final int boxStreak;
  final DateTime? boxOpenedOn;

  factory DecorRecord.fromRow(Map<String, dynamic> row) {
    DecorItem? item(Object? name) =>
        DecorItem.values.where((i) => i.name == name).firstOrNull;
    final owned = {
      for (final n in (row['owned'] as List?) ?? const []) ?item(n),
    };
    final equipped = <DecorSlot, DecorItem>{
      for (final n in (row['equipped'] as List?) ?? const [])
        if (item(n) case final i? when owned.contains(i)) i.slot: i,
    };
    final opened = row['box_opened_on'] as String?;
    return DecorRecord(
      decor: DecorState(
        pieces: (row['pieces'] as num?)?.toInt() ?? 0,
        owned: owned,
        equipped: equipped,
      ),
      boxStreak: (row['box_streak'] as num?)?.toInt() ?? 0,
      boxOpenedOn: opened == null ? null : DateTime.parse(opened),
    );
  }
}

/// 꾸미기 서버 저장. 하루 한 번·값·선물 조건은 서버가 지킨다.
class DecorRepository {
  DecorRepository(this._client);

  final SupabaseClient _client;

  Future<DecorRecord> fetch() async {
    final row = await _client
        .from('decor_inventory')
        .select('pieces, owned, equipped, box_streak, box_opened_on')
        .maybeSingle();
    return row == null ? const DecorRecord() : DecorRecord.fromRow(row);
  }

  /// 오늘 상자: 조각 1개, 7일 연속이면 서버가 고른 선물 아이템 이름
  Future<String?> openTodayBox() => _client.rpc<String?>('open_today_box');

  /// 이번 달 20일 출석 선물
  Future<String?> claimMonthly() => _client.rpc<String?>('claim_monthly_decor');

  Future<void> buy(DecorItem item) =>
      _client.rpc<void>('buy_decor', params: {'p_item': item.name});

  Future<void> equip(DecorItem item, {required bool on}) => _client.rpc<void>(
    'equip_decor',
    params: {'p_item': item.name, 'p_on': on},
  );
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final decorRepositoryProvider = Provider<DecorRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return DecorRepository(Supabase.instance.client);
});

/// 서버에 남은 꾸미기
final remoteDecorProvider = FutureProvider<DecorRecord?>((ref) async {
  return ref.watch(decorRepositoryProvider)?.fetch();
});
