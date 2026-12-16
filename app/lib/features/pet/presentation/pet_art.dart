import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/emoji.dart';
import '../application/pet.dart';

/// 펫 그림 파일 경로 (확정안 부록: `pet_{dog|cat|duck}_{1~5|welcome}.png`)
String petArtPath(PetSpecies species, {int? stage, bool welcome = false}) =>
    'assets/pets/pet_${species.name}_${welcome ? 'welcome' : stage}.png';

/// 앱에 들어 있는 펫 그림 경로. 못 읽으면 빈 집합 (이모지로 보여 준다).
final petArtAssetsProvider = FutureProvider<Set<String>>((ref) async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest
        .listAssets()
        .where((a) => a.startsWith('assets/pets/'))
        .toSet();
  } on Object {
    return const {};
  }
});

/// 펫 그림. 지금 단계 그림이 있으면 그림을, 아직 없으면 이모지를 보여 준다
/// (그림 18장은 AI로 만드는 중이라 파일만 넣으면 바뀐다).
class PetArt extends ConsumerWidget {
  const PetArt(
    this.pet, {
    super.key,
    required this.size,
    this.body = false,
    this.welcome = false,
  });

  final PetState pet;
  final double size;

  /// 이모지로 보일 때 얼굴 대신 온몸
  final bool body;

  /// 오래 쉬다 다시 만난 반가운 그림
  final bool welcome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = petArtPath(pet.species, stage: pet.stage, welcome: welcome);
    final has = ref.watch(petArtAssetsProvider).value?.contains(path) ?? false;
    final emoji = Emoji(body ? pet.species.body : pet.species.face, size: size);
    if (!has) return emoji;
    return Image.asset(
      path,
      width: size,
      height: size,
      errorBuilder: (_, _, _) => emoji,
    );
  }
}
