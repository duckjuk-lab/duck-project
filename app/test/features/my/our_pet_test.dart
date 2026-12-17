import 'package:duck_app/features/my/application/our_pet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('다음 생일까지 남은 날: 오늘이면 0, 지났으면 내년까지', () {
    const extra = OurPetExtra(birthMonth: 3, birthDay: 10);
    expect(extra.daysToBirthday(DateTime(2026, 3, 10, 18)), 0);
    expect(extra.daysToBirthday(DateTime(2026, 3, 9)), 1);
    expect(extra.daysToBirthday(DateTime(2026, 3, 11)), 364);
    expect(const OurPetExtra().daysToBirthday(DateTime(2026)), isNull);
  });

  test('생일·사진은 저장소에 남는다', () async {
    final store = MemoryOurPetStore();
    final c = ProviderContainer(
      overrides: [ourPetStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    await c
        .read(ourPetProvider.notifier)
        .update(
          const OurPetExtra(photoPath: '/a.jpg', birthMonth: 5, birthDay: 1),
        );
    expect(store.load().birthMonth, 5);
    expect(store.load().photoPath, '/a.jpg');
  });
}
