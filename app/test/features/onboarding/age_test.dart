import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/benefit/application/offerwall.dart';
import 'package:duck_app/features/onboarding/application/age.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 17);

  test('출생연도만으로는 생일을 몰라 어린 쪽 나이로 본다', () {
    expect(youngestAge(2008, now), 17);
    expect(maybeMinor(2008, now), isTrue);
    // 2007년생은 생일이 지났으면 19세지만, 아직 18세일 수 있다
    expect(maybeMinor(2007, now), isTrue);
    expect(maybeMinor(2006, now), isFalse);
    // 모르면 청소년으로 본다
    expect(maybeMinor(null, now), isTrue);
  });

  test('만 14세 미만일 수 있으면 가입을 받지 않는다', () {
    expect(tooYoungToJoin(2012, now), isTrue);
    expect(tooYoungToJoin(2011, now), isFalse);
    expect(birthYearChoices(now).first, 2012);
    expect(birthYearChoices(now).last, 1930);
  });

  group('청소년에게 금융·성인 미션을 숨긴다', () {
    Future<List<Offer>> offersFor(int year) async {
      final container = ProviderContainer(
        overrides: [clockProvider.overrideWithValue(() => now)],
      );
      addTearDown(container.dispose);
      await container.read(birthYearProvider.notifier).set(year);
      return container.read(ageOffersProvider);
    }

    test('성인에게는 모두 보인다', () async {
      expect(await offersFor(1994), sampleOffers);
    });

    test('청소년에게는 금융 미션이 없다', () async {
      final offers = await offersFor(2009);
      expect(offers.any((o) => o.kind == OfferKind.finance), isFalse);
      expect(offers.length, sampleOffers.where((o) => !o.forAdultsOnly).length);
      expect(offers, isNotEmpty);
    });
  });
}
