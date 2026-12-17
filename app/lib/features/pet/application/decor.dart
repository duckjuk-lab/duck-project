import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';

import 'dart:async';

import '../data/decor_repository.dart';

/// 꾸미기 (기획서 3-2 꾸미기 상점, 운영 기획 5).
///
/// 개발 제안 (논의 필요):
/// - 꾸미기 아이템은 포인트가 아니라 "꾸미기 조각"으로 산다. 포인트로 팔지(#5)는 회의 안건이라 아직 열지 않는다.
/// - 조각은 돈이 들지 않는 보상: 오늘 상자 1개, 오늘 상자 7일 연속·이번 달 20일 출석이면 아이템 하나를 선물.
/// - 자리는 셋: 머리·옷·방. 자리마다 하나만 걸친다. 아이템은 지금 이모지로 대신하고 그림이 생기면 바꾼다.
/// - 이 휴대폰에만 둔다. 펫 기록을 서버로 옮길 때 함께 옮긴다.
enum DecorSlot {
  head('머리'),
  outfit('옷'),
  room('방');

  const DecorSlot(this.label);
  final String label;
}

enum DecorItem {
  duckCap(
    '오리 모자',
    DecorSlot.head,
    3,
    EmojiAsset.billedCap,
    AppColors.primaryTint,
  ),
  checkScarf(
    '체크 스카프',
    DecorSlot.outfit,
    3,
    EmojiAsset.scarf,
    AppColors.tileBlue,
  ),
  stripedTee(
    '줄무늬 티셔츠',
    DecorSlot.outfit,
    4,
    EmojiAsset.tShirt,
    AppColors.tileMint,
  ),
  boneToy('뼈다귀 장난감', DecorSlot.room, 2, EmojiAsset.bone, AppColors.tilePowder),
  teddyBear(
    '곰돌이 인형',
    DecorSlot.room,
    5,
    EmojiAsset.teddyBear,
    AppColors.tileLilac,
  ),
  tinyTv(
    '작은 텔레비전',
    DecorSlot.room,
    6,
    EmojiAsset.television,
    AppColors.tileBlue,
  );

  const DecorItem(this.title, this.slot, this.price, this.emoji, this.tile);

  final String title;
  final DecorSlot slot;

  /// 꾸미기 조각 몇 개
  final int price;
  final EmojiAsset emoji;
  final Color tile;
}

class DecorState {
  const DecorState({
    this.pieces = 0,
    this.owned = const {},
    this.equipped = const {},
  });

  /// 가진 꾸미기 조각
  final int pieces;
  final Set<DecorItem> owned;
  final Map<DecorSlot, DecorItem> equipped;

  bool isEquipped(DecorItem item) => equipped[item.slot] == item;

  DecorState copyWith({
    int? pieces,
    Set<DecorItem>? owned,
    Map<DecorSlot, DecorItem>? equipped,
  }) => DecorState(
    pieces: pieces ?? this.pieces,
    owned: owned ?? this.owned,
    equipped: equipped ?? this.equipped,
  );
}

/// 시안·테스트 예시: 조각 4개, 체크 스카프를 걸쳤다
const sampleDecor = DecorState(
  pieces: 4,
  owned: {DecorItem.checkScarf},
  equipped: {DecorSlot.outfit: DecorItem.checkScarf},
);

abstract class DecorStore {
  DecorState load();
  Future<void> save(DecorState state);
}

class MemoryDecorStore implements DecorStore {
  MemoryDecorStore([this._state = sampleDecor]);

  DecorState _state;

  @override
  DecorState load() => _state;

  @override
  Future<void> save(DecorState state) async => _state = state;
}

class PrefsDecorStore implements DecorStore {
  PrefsDecorStore(this._prefs);

  final SharedPreferences _prefs;
  static const _pieces = 'decor.pieces';
  static const _owned = 'decor.owned';
  static const _equipped = 'decor.equipped';

  DecorItem? _item(String name) =>
      DecorItem.values.where((i) => i.name == name).firstOrNull;

  @override
  DecorState load() {
    final owned = {
      for (final n in _prefs.getStringList(_owned) ?? const <String>[])
        ?_item(n),
    };
    final equipped = <DecorSlot, DecorItem>{
      for (final n in _prefs.getStringList(_equipped) ?? const <String>[])
        if (_item(n) case final i? when owned.contains(i)) i.slot: i,
    };
    return DecorState(
      pieces: _prefs.getInt(_pieces) ?? 0,
      owned: owned,
      equipped: equipped,
    );
  }

  @override
  Future<void> save(DecorState s) async {
    await _prefs.setInt(_pieces, s.pieces);
    await _prefs.setStringList(_owned, [for (final i in s.owned) i.name]);
    await _prefs.setStringList(_equipped, [
      for (final i in s.equipped.values) i.name,
    ]);
  }
}

/// 앱 시작 때 기기 저장소로 바꾼다. 테스트·둘러보기는 예시.
final decorStoreProvider = Provider<DecorStore>((ref) => MemoryDecorStore());

class DecorController extends Notifier<DecorState> {
  /// 서버가 있으면 서버 기록, 없으면 이 기기(둘러보기·테스트는 예시)
  @override
  DecorState build() {
    if (ref.watch(decorRepositoryProvider) == null) {
      return ref.watch(decorStoreProvider).load();
    }
    return ref.watch(remoteDecorProvider).value?.decor ?? const DecorState();
  }

  bool get _server => ref.read(decorRepositoryProvider) != null;

  /// 화면을 먼저 바꾼다. 서버가 없으면 이 기기에 남긴다.
  /// 서버가 있으면 조각·선물은 서버가 오늘 상자·출석 때 함께 센다 ([syncDecor]).
  void _set(DecorState next) {
    state = next;
    if (!_server) ref.read(decorStoreProvider).save(next);
  }

  /// 조각으로 산다. 조각이 모자라거나 이미 있으면 false. 사면 바로 걸친다.
  bool buy(DecorItem item) {
    if (state.owned.contains(item) || state.pieces < item.price) return false;
    _set(
      state.copyWith(
        pieces: state.pieces - item.price,
        owned: {...state.owned, item},
        equipped: {...state.equipped, item.slot: item},
      ),
    );
    syncDecor(ref, (repo) => repo.buy(item));
    return true;
  }

  /// 걸치기 / 벗기
  void toggleEquip(DecorItem item) {
    if (!state.owned.contains(item)) return;
    final next = {...state.equipped};
    if (next[item.slot] == item) {
      next.remove(item.slot);
    } else {
      next[item.slot] = item;
    }
    _set(state.copyWith(equipped: next));
    final on = next[item.slot] == item;
    syncDecor(ref, (repo) => repo.equip(item, on: on));
  }

  void addPieces(int n) => _set(state.copyWith(pieces: state.pieces + n));

  /// 아직 없는 아이템 하나를 선물한다 (싼 것부터). 다 있으면 조각 3개.
  DecorItem? giftItem() {
    final left = [
      for (final i in DecorItem.values)
        if (!state.owned.contains(i)) i,
    ]..sort((a, b) => a.price.compareTo(b.price));
    if (left.isEmpty) {
      addPieces(decorGiftFallbackPieces);
      return null;
    }
    _set(state.copyWith(owned: {...state.owned, left.first}));
    return left.first;
  }
}

/// 서버에 보내고, 실패하면 서버 값으로 다시 맞춘다
void syncDecor(Ref ref, Future<void> Function(DecorRepository repo) send) {
  final repo = ref.read(decorRepositoryProvider);
  if (repo == null) return;
  unawaited(
    send(repo).catchError((Object e) {
      debugPrint('[decor] 서버 저장 실패: $e');
      ref.invalidate(remoteDecorProvider);
    }),
  );
}

/// 아이템을 다 가졌을 때 선물 대신 주는 조각
const decorGiftFallbackPieces = 3;

final decorProvider = NotifierProvider<DecorController, DecorState>(
  DecorController.new,
);
