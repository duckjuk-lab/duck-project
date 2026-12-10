import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../rewards/application/reward_rules.dart';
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

/// 한 단계에 필요한 먹이
const foodPerStage = petGrowFood ~/ petStages;

class PetState {
  const PetState({
    required this.name,
    required this.species,
    required this.totalFed,
    required this.lastFedAt,
    required this.fedToday,
  });

  final String name;
  final PetSpecies species;

  /// 지금까지 준 먹이. [petGrowFood] 개가 되면 다 자라고 기프티콘을 받는다.
  final int totalFed;
  final DateTime lastFedAt;
  final int fedToday;

  bool get grown => totalFed >= petGrowFood;

  /// 1~5
  int get stage => grown ? petStages : totalFed ~/ foodPerStage + 1;

  /// 지금 단계 안에서 얼마나 자랐는지 (0~1)
  double get stageProgress =>
      grown ? 1 : (totalFed % foodPerStage) / foodPerStage;

  String get stageName => petStageNames[stage - 1];

  /// 다음 단계까지 남은 먹이 (마지막 단계면 다 자랄 때까지)
  int get foodToNextStage =>
      grown ? 0 : math.min(stage * foodPerStage, petGrowFood) - totalFed;

  /// 다 자랄 때까지 남은 먹이
  int get foodToGrow => math.max(0, petGrowFood - totalFed);

  /// 매일 오면 다 자랄 때까지 남은 날 (하루 최대로 모은다고 보고)
  int get daysToFullyGrown => (foodToGrow / expectedDailyFood).ceil();

  Hunger hunger(DateTime now) => Hunger.fromElapsed(now.difference(lastFedAt));

  /// 배부름 막대 (12시간이면 0)
  double fullness(DateTime now) {
    final hours = now.difference(lastFedAt).inMinutes / 60;
    return (1 - hours / 12).clamp(0, 1).toDouble();
  }

  PetState copyWith({
    String? name,
    PetSpecies? species,
    int? totalFed,
    DateTime? lastFedAt,
    int? fedToday,
  }) {
    return PetState(
      name: name ?? this.name,
      species: species ?? this.species,
      totalFed: totalFed ?? this.totalFed,
      lastFedAt: lastFedAt ?? this.lastFedAt,
      fedToday: fedToday ?? this.fedToday,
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
      // 시안 예시: 3단계 52%
      totalFed: 1008,
      lastFedAt: now.subtract(const Duration(hours: 9)),
      fedToday: 3,
    );
  }

  /// 먹이 1개 주기. 먹이가 없으면 false.
  bool feed() {
    if (!ref.read(walletProvider.notifier).useFood()) return false;
    // 다 자란 뒤 기프티콘 발송은 서버가 한다 (기프티쇼 비즈 API)
    state = state.copyWith(
      totalFed: state.totalFed + 1,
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
