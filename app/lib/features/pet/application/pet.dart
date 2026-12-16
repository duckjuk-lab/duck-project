import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/korean.dart';
import '../../rewards/application/reward_rules.dart';
import '../../rewards/application/wallet.dart';

enum PetSpecies {
  // petName: 사용자가 짓지 않는 고정 이름 (확정안 #3). 조사는 josa() 로 붙인다 (콩떡이, 인절미가)
  dog('강아지', EmojiAsset.dogFace, EmojiAsset.dog, petName: '콩떡', cry: '멍!'),
  cat('고양이', EmojiAsset.catFace, EmojiAsset.catFace, petName: '인절미', cry: '냥'),
  duck('오리', EmojiAsset.duck, EmojiAsset.duck, petName: '두부', cry: '꽥!');

  const PetSpecies(
    this.label,
    this.face,
    this.body, {
    required this.petName,
    required this.cry,
  });
  final String label;
  final String petName;

  /// 일상 대사 끝에 붙는 울음소리 (종마다 말투만 다르게)
  final String cry;
  final EmojiAsset face;
  final EmojiAsset body;
}

/// 배부름 상태: 0~4시간 / 4~8시간 / 8~48시간 / 48시간 넘음.
/// 오래 안 와도 아프거나 떠나지 않는다. 벌 대신 "기다렸어요" (기획서 P0-11).
enum Hunger {
  full('배불러요'),
  peckish('출출해요'),
  hungry('배고파요…'),
  waiting('기다렸어요');

  const Hunger(this.label);
  final String label;

  static Hunger fromElapsed(Duration elapsed) {
    if (elapsed < const Duration(hours: 4)) return Hunger.full;
    if (elapsed < const Duration(hours: 8)) return Hunger.peckish;
    if (elapsed < waitingAfter) return Hunger.hungry;
    return Hunger.waiting;
  }

  /// 이만큼 안 오면 배고픔 대신 반가워하는 상태가 된다
  static const waitingAfter = Duration(hours: 48);
}

/// 펫을 쓰다듬었을 때 대사 (배부름 상태별). 말풍선 기본 문구(상태 이름)와 겹치지 않게 쓴다.
const petTouchLines = {
  Hunger.full: ['헤헤, 좋아요', '더 쓰다듬어 주세요', '기분 최고예요', '간질간질해요', '같이 놀아요!'],
  Hunger.peckish: ['배가 조금 고파요', '밥 시간 언제예요?', '간식 생각나요', '쓰다듬어 줘서 좋아요', '꼬르륵…'],
  Hunger.hungry: ['배에서 소리 나요', '먹이 주세요', '밥 먹고 싶어요', '꼬르륵 소리 들려요?', '조금만 주세요…'],
  Hunger.waiting: ['보고 싶었어요!', '어디 갔었어요?', '다시 와 줘서 좋아요', '기다리고 있었어요', '반가워요!'],
};

/// "기다렸어요"(48시간 넘게 쉼) 상태에서 먹이를 받았을 때 (기획서 P0-11)
const petReunionLine = '다시 만나서 반가워요';

/// 배고파요가 됐을 때 펫 말투 푸시 문구 (기획서 5-2-4 #9). 서버 발송 시 같은 문구를 쓴다.
String petHungryPush(String name) => '${josa(name, '가', '이')} 배고파해요';

/// 너무 많이 쓰다듬으면 한 번 하는 말
const petTickledLine = '간지러워요!';

/// 오늘의 펫 소식 한 줄 (기획서 P0-4). 하루 동안 같은 문구를 보여 준다.
/// 위 조건이 먼저: 단계 업 임박 → 연속 출석 7의 배수 → 오래 쉬고 옴 → 요일 → 시간대 → 일상.
String petNewsLine(PetState pet, {required int streak, required DateTime now}) {
  if (!pet.grown && pet.stage < petStages && pet.foodToNextStage <= 30) {
    final next = petStageNames[pet.stage];
    return '먹이 ${pet.foodToNextStage}개만 더 먹으면 ${josa(next, '가', '이')} 돼요!';
  }
  if (streak > 0 && streak % 7 == 0) return '우리 벌써 $streak일째예요';
  if (now.difference(pet.lastFedAt) >= const Duration(days: 3)) {
    return '기다렸어요! 보고 싶었어요';
  }
  final cry = pet.species.cry;
  if (now.weekday == DateTime.monday) return '월요일엔 간식이 더 맛있어요 $cry';
  if (now.weekday == DateTime.friday) return '내일은 주말이에요! $cry';
  if (now.hour >= 5 && now.hour < 10) return '잘 잤어요? $cry';
  if (now.hour >= 21 || now.hour < 5) return '오늘도 고마웠어요 $cry';
  final lines = _dailyLines[pet.stage - 1];
  // 날마다 바뀌고 하루 안에서는 같다
  final day = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(2026)).inDays;
  return '${lines[day % lines.length]} $cry';
}

/// 성장 단계별 일상 대사 (앱 기본 문구. 운영 문구는 서버로 옮긴다)
const _dailyLines = [
  ['세상이 다 신기해요', '오늘은 뭐 하고 놀아요?', '낮잠 자고 일어났어요', '작은 것도 재밌어요'],
  ['오늘은 더 빨리 뛰었어요', '꼬리 잡기 연습 중이에요', '창밖에 새가 왔어요', '장난감 어디 갔지?'],
  ['새로운 걸 배우고 싶어요', '오늘은 산책 가고 싶어요', '친구가 생기면 좋겠어요', '공 던져 주세요'],
  ['요즘 생각이 많아요', '거울 보니 많이 컸어요', '혼자서도 잘 놀아요', '오늘 하루 어땠어요?'],
  ['곧 다 자라요, 고마워요', '같이 걸어온 길이 좋아요', '오늘도 곁에 있어 줘서 좋아요', '든든하죠?'],
];

/// 성장 5단계 (이름은 임시)
const petStageNames = ['아기', '꼬마', '어린이', '청소년', '어른'];

/// 한 단계에 필요한 먹이
const foodPerStage = petGrowFood ~/ petStages;

/// 걸음 보상: 하루 이만큼 걸으면 먹이를 준다
const stepGoal = 5000;
const stepFood = 3;

/// 밥 시간 (기획서 3-5). 구간 안에 먹이를 1개 이상 주면 "먹었어요". 보상은 연출뿐.
/// 시간은 회의에서 바뀔 수 있어 여기 한 곳에만 둔다.
enum Meal {
  breakfast('아침', 7, 10, '아침밥 최고예요!'),
  lunch('점심', 11, 14, '점심 먹으니 힘이 나요'),
  dinner('저녁', 18, 21, '저녁 먹고 졸려요…');

  const Meal(this.label, this.startHour, this.endHour, this.fedLine);

  final String label;

  /// [startHour] 시 정각부터 [endHour] 시 정각 전까지
  final int startHour;
  final int endHour;

  /// 밥 시간에 먹으면 하는 말 (1차 한 개, 구간별 5개로 늘릴 예정)
  final String fedLine;

  bool contains(DateTime t) => t.hour >= startHour && t.hour < endHour;

  /// 지금이 밥 시간이면 그 끼니
  static Meal? at(DateTime t) {
    for (final m in values) {
      if (m.contains(t)) return m;
    }
    return null;
  }

  /// 아직 시작하지 않은 다음 끼니 (오늘 안에서)
  static Meal? next(DateTime t) {
    for (final m in values) {
      if (t.hour < m.startHour) return m;
    }
    return null;
  }
}

/// 밥 시간 안의 배지: `지금 아침밥 시간` / `아침밥 먹었어요`. 밥 시간 밖에는 null.
String? mealBadge(PetState pet, DateTime now) {
  final meal = Meal.at(now);
  if (meal == null) return null;
  return pet.mealsToday.contains(meal)
      ? '${meal.label}밥 먹었어요'
      : '지금 ${meal.label}밥 시간';
}

/// 다음 밥 시간까지: `점심까지 2시간`. 오늘 남은 끼니가 없으면 `내일 아침 7시`.
String nextMealLabel(DateTime now) {
  final next = Meal.next(now);
  if (next == null) {
    return '내일 ${Meal.breakfast.label} ${Meal.breakfast.startHour}시';
  }
  final start = DateTime(now.year, now.month, now.day, next.startHour);
  final left = start.difference(now);
  final text = left.inMinutes < 60
      ? '${left.inMinutes}분'
      : '${(left.inMinutes / 60).ceil()}시간';
  return '${next.label}까지 $text';
}

/// 홈 펫 카드 밥 시간 배지 (확정안 3-2): 밥 시간 안이면 [mealBadge], 밖이면 다음 밥 시간까지.
/// 먹이 수는 펫 탭에서만 보여 준다.
String mealStatusLabel(PetState pet, DateTime now) =>
    mealBadge(pet, now) ?? nextMealLabel(now);

class PetState {
  const PetState({
    required this.name,
    required this.species,
    required this.totalFed,
    required this.lastFedAt,
    required this.fedToday,
    this.mealsToday = const {},
    this.adoptedAt,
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

  /// 오늘 밥 시간 안에 먹은 끼니 (기획서 3-5 밥 시간)
  final Set<Meal> mealsToday;

  /// 펫을 데려온 날 (함께한 날 n일). 모르면 null.
  final DateTime? adoptedAt;

  /// 데려온 날을 1일째로 센 함께한 날. 모르면 null.
  int? daysTogether(DateTime now) {
    final a = adoptedAt;
    if (a == null) return null;
    final from = DateTime(a.year, a.month, a.day);
    return DateTime(now.year, now.month, now.day).difference(from).inDays + 1;
  }

  PetState copyWith({
    String? name,
    PetSpecies? species,
    int? totalFed,
    DateTime? lastFedAt,
    int? fedToday,
    Set<Meal>? mealsToday,
    DateTime? adoptedAt,
  }) {
    return PetState(
      name: name ?? this.name,
      species: species ?? this.species,
      totalFed: totalFed ?? this.totalFed,
      lastFedAt: lastFedAt ?? this.lastFedAt,
      fedToday: fedToday ?? this.fedToday,
      mealsToday: mealsToday ?? this.mealsToday,
      adoptedAt: adoptedAt ?? this.adoptedAt,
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
      // 시안 예시: 3주 넘게 함께했다
      adoptedAt: now.subtract(const Duration(days: 23)),
    );
  }

  /// 먹이 1개 주기. 먹이가 없으면 false.
  bool feed() {
    if (!ref.read(walletProvider.notifier).useFood()) return false;
    final now = ref.read(clockProvider)();
    final meal = Meal.at(now);
    // 다 자란 뒤 기프티콘 발송은 서버가 한다 (기프티쇼 비즈 API)
    state = state.copyWith(
      totalFed: state.totalFed + 1,
      lastFedAt: now,
      fedToday: state.fedToday + 1,
      mealsToday: meal == null ? null : {...state.mealsToday, meal},
    );
    return true;
  }

  /// 온보딩 첫 먹이: 지갑 먹이를 쓰지 않고 한 번 준다 (첫 성공 경험)
  void welcomeFeed() {
    state = state.copyWith(
      totalFed: state.totalFed + 1,
      lastFedAt: ref.read(clockProvider)(),
      fedToday: state.fedToday + 1,
    );
  }

  void adopt({required PetSpecies species, required String name}) {
    state = state.copyWith(
      species: species,
      name: name,
      adoptedAt: ref.read(clockProvider)(),
    );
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
