import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../application/wallet.dart';

/// 서버 지갑을 읽은 결과
class WalletSnapshot {
  const WalletSnapshot({
    required this.points,
    required this.pointsToday,
    required this.food,
    required this.foodToday,
    required this.history,
  });

  /// DB 행으로 만든다. [now] 와 같은 날(기기 시간 기준)의 적립을 "오늘" 로 센다.
  factory WalletSnapshot.fromRows({
    required List<Map<String, dynamic>> wallets,
    required List<Map<String, dynamic>> ledger,
    required DateTime now,
  }) {
    int balance(String currency) => wallets
        .where((w) => w['currency'] == currency)
        .fold(0, (sum, w) => sum + (w['balance'] as num).toInt());

    final today = DateTime(now.year, now.month, now.day);
    var pointsToday = 0;
    var foodToday = 0;
    final history = <PointEntry>[];
    for (final row in ledger) {
      final at = DateTime.parse(row['created_at'] as String).toLocal();
      final delta = (row['delta'] as num).toInt();
      final isToday = !at.isBefore(today);
      switch (row['currency']) {
        case 'point':
          history.add(
            PointEntry(
              at: at,
              title: ledgerTitle(row['source'] as String),
              points: delta,
            ),
          );
          if (isToday && delta > 0) pointsToday += delta;
        case 'care':
          if (isToday && delta > 0) foodToday += delta;
      }
    }
    history.sort((a, b) => b.at.compareTo(a.at));

    return WalletSnapshot(
      points: balance('point'),
      pointsToday: pointsToday,
      food: balance('care'),
      foodToday: foodToday,
      history: history,
    );
  }

  final int points;
  final int pointsToday;
  final int food;
  final int foodToday;

  /// 포인트 내역 (최근 것이 앞)
  final List<PointEntry> history;
}

/// 원장 `source` 를 내역에 보일 이름으로
String ledgerTitle(String source) => switch (source) {
  'mission' => '미션 보상',
  'redemption' => PointTitle.exchange,
  'redemption_refund' => '${PointTitle.exchange} 취소',
  'provider' => '광고·제휴 적립',
  'admin' => '운영 지급',
  _ => '포인트 변동',
};

/// 지갑 잔액과 원장. 쓰기(지급·차감)는 서버 RPC 만 한다.
class WalletRepository {
  WalletRepository(this._client);

  final SupabaseClient _client;

  /// 내역은 최근 [historyLimit] 건만 읽는다 (데이터 전송량 절약)
  static const historyLimit = 100;

  Future<WalletSnapshot> load(DateTime now) async {
    final (wallets, ledger) = await (
      _client.from('wallets').select('currency, balance'),
      _client
          .from('wallet_ledger')
          .select('currency, delta, source, created_at')
          .order('created_at', ascending: false)
          .limit(historyLimit),
    ).wait;
    return WalletSnapshot.fromRows(wallets: wallets, ledger: ledger, now: now);
  }
}

/// 서버 없이 실행할 때(테스트, SUPABASE_URL 미설정)는 null
final walletRepositoryProvider = Provider<WalletRepository?>((ref) {
  if (!Env.hasSupabase) return null;
  return WalletRepository(Supabase.instance.client);
});
