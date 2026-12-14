import 'package:duck_app/features/redemption/application/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 9, 10);
  Coupon coupon(String id, DateTime until, {bool used = false}) => Coupon(
    id: id,
    product: productById('iced-americano'),
    barcode: '0',
    validUntil: until,
    used: used,
  );

  test('7일 안에 만료되는 안 쓴 기프티콘만 곧 만료로 본다', () {
    expect(coupon('a', DateTime(2026, 12, 9, 23)).daysLeft(now), 0);
    expect(coupon('a', DateTime(2026, 12, 16)).expiringSoon(now), isTrue);
    expect(coupon('b', DateTime(2026, 12, 17)).expiringSoon(now), isFalse);
    expect(coupon('c', DateTime(2026, 12, 8)).expiringSoon(now), isFalse);
    expect(
      coupon('d', DateTime(2026, 12, 10), used: true).expiringSoon(now),
      isFalse,
    );
  });

  test('만료가 가까운 것부터 정렬한다', () {
    final sorted = sortByExpiry([
      coupon('late', DateTime(2027)),
      coupon('soon', DateTime(2026, 12, 11)),
    ]);
    expect(sorted.map((c) => c.id), ['soon', 'late']);
  });
}
