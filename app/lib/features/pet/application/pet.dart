import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../rewards/application/wallet.dart';

enum PetSpecies {
  // petName: 사용자가 짓지 않는 고정 이름 (임시. 확정되면 여기만 바꾼다)
  dog('강아지', EmojiAsset.dogFace, EmojiAsset.dog, petName: '멍뭉이'),
  cat('고양이', EmojiAsset.catFace, EmojiAsset.catFace, petName: '냐옹이'),
  duck('오리', EmojiAsset.duck, EmojiAsset.duck, petName: '오리');

  const PetSpecies(this.label, this.face, this.body, {required this.petName});
  final String label;
  final String petName;
  final EmojiAsset face;
  final EmojiAsset body;
}

/// 배부름 상태 (HANDOFF 상태 규칙 초안: 0~4시간 / 4~8시간 / 8시간 넘음)
enum Hunger {
  full('배불러요'),
  peckish('출출해요'),
  hungry('배고파요…');

  const Hunger(this.label);
  final String label;

  static Hunger fromElapsed(Duration elapsed) {
    if (elapsed < const Duration(hours: 4)) return Hunger.full;
    if (elapsed < const Duration(hours: 8)) return Hunger.peckish;
    return Hunger.hungry;
  }
}

/// 성장 5단계 (이름은 임시)
const petStageNames = ['아기', '꼬마', '어린이', '청소년', '어른'];

class PetState {
  const PetState({
    required this.name,
    required this.species,
    required this.stage,
    required this.stageProgress,
    required this.lastFedAt,
    required this.fedToday,
    required this.daysToFullyGrown,
  });

  final String name;
  final PetSpecies species;

  /// 1~5
  final int stage;
  final double stageProgress;
  final DateTime lastFedAt;
  final int fedToday;
  final int daysToFullyGrown;

  String get stageName => petStageNames[stage - 1];

  Hunger hunger(DateTime now) => Hunger.fromElapsed(now.difference(lastFedAt));

  /// 배부름 막대 (12시간이면 0)
  double fullness(DateTime now) {
    final hours = now.difference(lastFedAt).inMinutes / 60;
    return (1 - hours / 12).clamp(0, 1).toDouble();
  }

  PetState copyWith({
    String? name,
    PetSpecies? species,
    DateTime? lastFedAt,
    int? fedToday,
  }) {
    return PetState(
      name: name ?? this.name,
      species: species ?? this.species,
      stage: stage,
      stageProgress: stageProgress,
      lastFedAt: lastFedAt ?? this.lastFedAt,
      fedToday: fedToday ?? this.fedToday,
      daysToFullyGrown: daysToFullyGrown,
    );
  }
}

class PetController extends Notifier<PetState> {
  @override
  PetState build() {
    final now = ref.read(clockProvider)();
    return PetState(
      name: PetSpecies.dog.petName,
      species: PetSpecies.dog,
      stage: 3,
      stageProgress: 0.52,
      lastFedAt: now.subtract(const Duration(hours: 9)),
      fedToday: 3,
      daysToFullyGrown: 18,
    );
  }

  /// 먹이 1개 주기. 먹이가 없으면 false.
  bool feed() {
    if (!ref.read(walletProvider.notifier).useFood()) return false;
    state = state.copyWith(
      lastFedAt: ref.read(clockProvider)(),
      fedToday: state.fedToday + 1,
    );
    return true;
  }

  void adopt({required PetSpecies species, required String name}) {
    state = state.copyWith(species: species, name: name);
  }
}

final petProvider = NotifierProvider<PetController, PetState>(
  PetController.new,
);

/// 오늘의 미션 (예시)
class PetMission {
  const PetMission({
    required this.id,
    required this.title,
    required this.current,
    required this.goal,
    required this.rewardFood,
    this.format = _plain,
  });

  final String id;
  final String title;
  final int current;
  final int goal;
  final int rewardFood;
  final String Function(int) format;

  bool get done => current >= goal;
  double get progress => goal == 0 ? 0 : current / goal;

  static String _plain(int v) => '$v';
}

final todayStepsProvider = Provider<int>((ref) => 3240);

/// 받기를 누른 미션 id
class ClaimedMissions extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void claim(String id, int food) {
    if (state.contains(id)) return;
    state = {...state, id};
    ref.read(walletProvider.notifier).earn(food: food);
  }
}

final claimedMissionsProvider = NotifierProvider<ClaimedMissions, Set<String>>(
  ClaimedMissions.new,
);
