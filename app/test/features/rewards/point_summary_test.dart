import 'package:duck_app/features/rewards/application/wallet.dart';
import 'package:duck_app/features/rewards/data/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 17, 10);

  test('이번 달 적립·사용 합계는 이번 달 줄만 센다', () {
    final (earned, spent) = monthTotals([
      PointEntry(at: DateTime(2026, 12, 1), title: '출석', points: 1),
      PointEntry(at: DateTime(2026, 12, 16), title: '충전소', points: 3000),
      PointEntry(at: DateTime(2026, 12, 10), title: '교환', points: -4700),
      PointEntry(at: DateTime(2026, 11, 30), title: '출석', points: 1),
      PointEntry(at: DateTime(2025, 12, 5), title: '출석', points: 1),
    ], now);
    expect((earned, spent), (3001, 4700));
  });

  test('서버 지갑의 이번 달 합계는 이번 달 줄을 따로 읽어 센다', () {
    final snap = WalletSnapshot.fromRows(
      wallets: const [],
      ledger: const [],
      month: const [
        {'delta': 5},
        {'delta': 3000},
        {'delta': -4700},
      ],
      now: now,
    );
    expect((snap.monthEarned, snap.monthSpent), (3005, 4700));
  });
}
