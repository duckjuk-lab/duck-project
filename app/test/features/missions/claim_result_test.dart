import 'package:duck_app/features/missions/data/missions_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('지급 성공 응답을 해석한다', () {
    final result = ClaimResult.fromJson({
      'status': 'claimed',
      'period_key': '2026-12-04',
      'currency': 'care',
      'amount': 10,
      'balance': 10,
    });

    expect(result.status, ClaimStatus.claimed);
    expect(result.amount, 10);
  });

  test('이미 받은 미션 응답을 해석한다', () {
    final result = ClaimResult.fromJson({
      'status': 'already_claimed',
      'period_key': '2026-12-04',
    });

    expect(result.status, ClaimStatus.alreadyClaimed);
    expect(result.amount, isNull);
  });

  test('알 수 없는 상태는 오류로 처리한다', () {
    expect(
      () => ClaimResult.fromJson({'status': 'weird', 'period_key': 'x'}),
      throwsFormatException,
    );
  });
}
