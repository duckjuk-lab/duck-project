import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import 'affection.dart';
import 'pet.dart';

/// 도감에 남은 다 키운 펫 (기획서 3-10 도감, 3-14 도감·2회차 펫)
///
/// 개발 제안 (논의 필요):
/// - 다 키운 펫은 "졸업"으로 도감에 남고, 그때 애정도 칭호도 함께 남긴다.
/// - 다음 친구는 세 종류 중 아무거나 (같은 종도 된다). 이름은 종마다 고정 이름 그대로.
/// - 새 친구의 애정도는 처음(낯가림)부터 다시 쌓는다.
/// - 2회차부터 받는 보상(먹이 2,000개 → 기프티콘)은 1회차와 같다.
class GraduatedPet {
  const GraduatedPet({
    required this.species,
    required this.name,
    required this.adoptedAt,
    required this.graduatedAt,
    required this.affectionTitle,
  });

  final PetSpecies species;
  final String name;
  final DateTime? adoptedAt;
  final DateTime graduatedAt;
  final String affectionTitle;

  /// 함께한 날 (데려온 날이 1일째). 모르면 null.
  int? get days {
    final a = adoptedAt;
    if (a == null) return null;
    final from = DateTime(a.year, a.month, a.day);
    final to = DateTime(graduatedAt.year, graduatedAt.month, graduatedAt.day);
    return to.difference(from).inDays + 1;
  }
}

class PetDexController extends Notifier<List<GraduatedPet>> {
  /// 서버 연동 전: 지금 키우는 펫이 첫 펫이라 비어 있다. 최근 졸업이 앞.
  @override
  List<GraduatedPet> build() => const [];

  /// 다 키운 펫을 졸업시키고 [species] 를 새로 데려온다. 아직 다 안 자랐으면 false.
  bool startNext(PetSpecies species) {
    final pet = ref.read(petProvider);
    if (!pet.grown) return false;
    final now = ref.read(clockProvider)();
    state = [
      GraduatedPet(
        species: pet.species,
        name: pet.name,
        adoptedAt: pet.adoptedAt,
        graduatedAt: now,
        affectionTitle: ref.read(affectionProvider).title,
      ),
      ...state,
    ];
    ref.read(petProvider.notifier).startOver(species);
    ref.read(affectionProvider.notifier).reset();
    return true;
  }
}

final petDexProvider = NotifierProvider<PetDexController, List<GraduatedPet>>(
  PetDexController.new,
);
