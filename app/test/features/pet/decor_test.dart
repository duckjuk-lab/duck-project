import 'package:duck_app/features/pet/application/decor.dart';
import 'package:duck_app/features/pet/data/decor_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  ProviderContainer make(DecorStore store) {
    final c = ProviderContainer(
      overrides: [decorStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('조각으로 사면 바로 걸치고, 같은 자리는 하나만', () {
    final c = make(MemoryDecorStore());
    final d = c.read(decorProvider.notifier);
    expect(d.buy(DecorItem.stripedTee), isTrue); // 조각 4개 → 0개
    final s = c.read(decorProvider);
    expect(s.pieces, 0);
    expect(s.equipped[DecorSlot.outfit], DecorItem.stripedTee);
    expect(s.owned, containsAll([DecorItem.checkScarf, DecorItem.stripedTee]));
    expect(d.buy(DecorItem.boneToy), isFalse, reason: '조각이 모자라다');
    d.toggleEquip(DecorItem.stripedTee);
    expect(c.read(decorProvider).equipped, isEmpty);
  });

  test('선물은 아직 없는 것 중 싼 것부터, 다 있으면 조각', () {
    final c = make(MemoryDecorStore(const DecorState()));
    final d = c.read(decorProvider.notifier);
    expect(d.giftItem(), DecorItem.boneToy);
    for (var i = 0; i < DecorItem.values.length - 1; i++) {
      expect(d.giftItem(), isNotNull);
    }
    expect(d.giftItem(), isNull);
    expect(c.read(decorProvider).pieces, decorGiftFallbackPieces);
  });

  test('휴대폰에 남겼다가 다시 읽는다', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = PrefsDecorStore(prefs);
    expect(store.load().pieces, 0);
    await store.save(
      const DecorState(
        pieces: 2,
        owned: {DecorItem.duckCap},
        equipped: {DecorSlot.head: DecorItem.duckCap},
      ),
    );
    final back = PrefsDecorStore(prefs).load();
    expect(back.pieces, 2);
    expect(back.isEquipped(DecorItem.duckCap), isTrue);
  });

  test('서버 행을 읽는다 (모르는 아이템·안 가진 걸친 것은 버린다)', () {
    final r = DecorRecord.fromRow({
      'pieces': 5,
      'owned': ['duckCap', 'crown'],
      'equipped': ['duckCap', 'tinyTv'],
      'box_streak': 3,
      'box_opened_on': '2026-12-17',
    });
    expect(r.decor.pieces, 5);
    expect(r.decor.owned, {DecorItem.duckCap});
    expect(r.decor.equipped, {DecorSlot.head: DecorItem.duckCap});
    expect(r.boxStreak, 3);
    expect(r.boxOpenedOn, DateTime(2026, 12, 17));
  });
}
