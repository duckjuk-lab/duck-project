import 'package:duck_app/features/benefit/application/offerwall.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('반려인에게는 반려 미션을 먼저, 아니면 포인트 높은 순', () {
    const state = OfferwallState();
    final plain = visibleOffers(sampleOffers, state);
    final petFirst = visibleOffers(sampleOffers, state, petFirst: true);

    // 반려 미션이 모두 앞에 온다
    final firstOther = petFirst.indexWhere((o) => !o.forPetOwners);
    expect(petFirst.skip(firstOther).any((o) => o.forPetOwners), isFalse);
    // 그 안에서는 포인트 높은 순 그대로
    final pets = petFirst.takeWhile((o) => o.forPetOwners).toList();
    for (var i = 1; i < pets.length; i++) {
      expect(pets[i - 1].points >= pets[i].points, isTrue);
    }
    // 같은 미션을 순서만 바꾼다
    expect(petFirst.toSet(), plain.toSet());
  });
}
