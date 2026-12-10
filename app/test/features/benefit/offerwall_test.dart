import 'package:duck_app/features/benefit/application/offerwall.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('오퍼월 포인트는 광고주 단가 × 우리 몫 60% × 유저 70%', () {
    // 운영 기획 예시: 설치 200원 → 84P
    expect(offerUserPoints(200), 84);
    expect(offerUserPoints(1000), 420);
    expect(offerUserPoints(10000), 4200);
  });
}
