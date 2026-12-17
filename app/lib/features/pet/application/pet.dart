import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/storage/day_store.dart';
import '../../../core/storage/local_store.dart';
import '../../rewards/application/reward_rules.dart';
import '../../rewards/application/wallet.dart';
import '../../rewards/data/wallet_repository.dart';

import 'dart:async';

import '../../../core/session/session.dart';
import '../data/pet_repository.dart';
import 'steps.dart';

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

/// 너무 많이 쓰다듬으면 한 번 하는 말
const petTickledLine = '간지러워요!';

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
  breakfast('아침', 7, 10),
  lunch('점심', 11, 14),
  dinner('저녁', 18, 21);

  const Meal(this.label, this.startHour, this.endHour);

  final String label;

  /// [startHour] 시 정각부터 [endHour] 시 정각 전까지
  final int startHour;
  final int endHour;

  /// 밥 시간에 먹으면 하는 말 (1차 한 개, 구간별 5개로 늘릴 예정)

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

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// [a] 가 [b] 의 전날인지
bool _isDayBefore(DateTime a, DateTime b) =>
    _sameDay(a, DateTime(b.year, b.month, b.day - 1));

/// 목표 카드 "어제보다" 한 줄. 적게 먹었을 때는 탓하지 않고 어제 양만 알려 준다.
String fedCompareLabel(int today, int yesterday) {
  if (today == 0 && yesterday == 0) return '오늘 첫 먹이를 기다려요';
  if (today > yesterday) return '어제보다 ${today - yesterday}개 더';
  if (today == yesterday) return '어제만큼 먹었어요';
  return '어제는 $yesterday개';
}

class PetState {
  const PetState({
    required this.name,
    required this.species,
    required this.totalFed,
    required this.lastFedAt,
    required this.fedToday,
    this.fedDayBefore = 0,
    this.mealsToday = const {},
    this.adoptedAt,
    this.reunitedAt,
  });

  final String name;
  final PetSpecies species;

  /// 지금까지 준 먹이. [petGrowFood] 개가 되면 다 자라고 기프티콘을 받는다.
  final int totalFed;
  final DateTime lastFedAt;

  /// [lastFedAt] 날에 준 먹이 수
  final int fedToday;

  /// [lastFedAt] 전날에 준 먹이 수 (목표 카드 "어제보다")
  final int fedDayBefore;

  /// [now] 날에 준 먹이 수
  int fedOn(DateTime now) => _sameDay(lastFedAt, now) ? fedToday : 0;

  /// [now] 전날에 준 먹이 수
  int fedDayBeforeOn(DateTime now) {
    if (_sameDay(lastFedAt, now)) return fedDayBefore;
    return _isDayBefore(lastFedAt, now) ? fedToday : 0;
  }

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

  /// 아직 한 번도 먹이를 받지 않았는지 (막 데려온 펫)
  bool get neverFed => totalFed == 0;

  /// 막 데려온 펫은 먹이를 기다린다 (첫 먹이를 주게 이끈다)
  Hunger hunger(DateTime now) =>
      neverFed ? Hunger.hungry : Hunger.fromElapsed(now.difference(lastFedAt));

  /// 배부름 막대 (12시간이면 0)
  double fullness(DateTime now) {
    if (neverFed) return 0;
    final hours = now.difference(lastFedAt).inMinutes / 60;
    return (1 - hours / 12).clamp(0, 1).toDouble();
  }

  /// 오늘 밥 시간 안에 먹은 끼니 (기획서 3-5 밥 시간)
  final Set<Meal> mealsToday;

  /// 펫을 데려온 날 (함께한 날 n일). 모르면 null.
  final DateTime? adoptedAt;

  /// "기다렸어요"(48시간 넘게 쉼) 뒤 처음 먹이를 받은 때
  final DateTime? reunitedAt;

  /// 오늘 오래 쉬다 다시 만났는지 (펫 소식 "다시 만나서 반가워요")
  bool reunitedOn(DateTime now) {
    final r = reunitedAt;
    return r != null &&
        r.year == now.year &&
        r.month == now.month &&
        r.day == now.day;
  }

  /// 데려온 날을 1일째로 센 함께한 날. 모르면 null.
  int? daysTogether(DateTime now) {
    final a = adoptedAt;
    if (a == null) return null;
    final from = DateTime(a.year, a.month, a.day);
    return DateTime(now.year, now.month, now.day).difference(from).inDays + 1;
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'species': species.name,
    'totalFed': totalFed,
    'lastFedAt': lastFedAt.toIso8601String(),
    'fedToday': fedToday,
    'fedDayBefore': fedDayBefore,
    'meals': [for (final m in mealsToday) m.name],
    'adoptedAt': ?adoptedAt?.toIso8601String(),
    'reunitedAt': ?reunitedAt?.toIso8601String(),
  };

  /// 기기에 남긴 펫. 끼니 기록은 마지막으로 먹은 날이 오늘일 때만 이어진다.
  static PetState fromJson(Map<String, Object?> j, DateTime now) {
    final lastFedAt = DateTime.parse(j['lastFedAt']! as String);
    DateTime? at(String key) {
      final v = j[key] as String?;
      return v == null ? null : DateTime.parse(v);
    }

    return PetState(
      name: j['name']! as String,
      species: PetSpecies.values.byName(j['species']! as String),
      totalFed: (j['totalFed']! as num).toInt(),
      lastFedAt: lastFedAt,
      fedToday: (j['fedToday']! as num).toInt(),
      fedDayBefore: (j['fedDayBefore'] as num?)?.toInt() ?? 0,
      mealsToday: _sameDay(lastFedAt, now)
          ? {
              for (final m in (j['meals'] as List? ?? const []))
                Meal.values.byName(m as String),
            }
          : const {},
      adoptedAt: at('adoptedAt'),
      reunitedAt: at('reunitedAt'),
    );
  }

  PetState copyWith({
    String? name,
    PetSpecies? species,
    int? totalFed,
    DateTime? lastFedAt,
    int? fedToday,
    int? fedDayBefore,
    Set<Meal>? mealsToday,
    DateTime? adoptedAt,
    DateTime? reunitedAt,
  }) {
    return PetState(
      name: name ?? this.name,
      species: species ?? this.species,
      totalFed: totalFed ?? this.totalFed,
      lastFedAt: lastFedAt ?? this.lastFedAt,
      fedToday: fedToday ?? this.fedToday,
      fedDayBefore: fedDayBefore ?? this.fedDayBefore,
      mealsToday: mealsToday ?? this.mealsToday,
      adoptedAt: adoptedAt ?? this.adoptedAt,
      reunitedAt: reunitedAt ?? this.reunitedAt,
    );
  }
}

/// 펫 상태를 남기는 기기 저장소 키.
/// 서버 회원은 먹인 수·데려온 날·동물을 서버(`game_pets`)에서도 읽어 맞춘다.
const petStoreKey = 'pet';

class PetController extends Notifier<PetState> {
  /// 바뀔 때마다 이 기기에 남긴다
  @override
  set state(PetState value) {
    super.state = value;
    ref.read(localStoreProvider).write(petStoreKey, jsonEncode(value.toJson()));
  }

  @override
  PetState build() {
    // 로그인하면 서버 펫으로 맞춘다 (휴대폰을 바꿔도 이어진다)
    ref.listen(sessionProvider.select((s) => s.loggedIn), (_, loggedIn) {
      if (loggedIn) unawaited(sync());
    }, fireImmediately: true);
    return _initial();
  }

  /// 서버 펫과 맞춘다. 같은 펫이면 더 많이 먹인 쪽(아직 못 보낸 먹이가 있을 수 있다),
  /// 다른 펫이면(새 휴대폰, 다른 기기에서 졸업) 서버를 따른다.
  Future<void> sync() async {
    final repo = ref.read(petRepositoryProvider);
    if (repo == null) return;
    final RemotePet? remote;
    try {
      remote = await repo.load();
    } catch (e) {
      debugPrint('[pet] 서버 펫을 읽지 못했어요: $e');
      return;
    }
    if (remote == null || !ref.mounted) return;
    final species = PetSpecies.values.asNameMap()[remote.species];
    if (species == null) return;
    final local = state;
    final adopted = local.adoptedAt;
    final samePet =
        local.species == species &&
        adopted != null &&
        _sameDay(adopted, remote.adoptedAt);
    if (samePet) {
      if (remote.totalFed > local.totalFed) {
        state = local.copyWith(
          totalFed: remote.totalFed,
          lastFedAt: remote.lastFedAt,
        );
      }
      return;
    }
    final lastFedAt = remote.lastFedAt ?? remote.adoptedAt;
    state = PetState(
      name: species.petName,
      species: species,
      totalFed: remote.totalFed,
      lastFedAt: lastFedAt,
      // 오늘 먹인 수·끼니는 이 기기 기록이라 새로 센다
      fedToday: 0,
      adoptedAt: remote.adoptedAt,
      mealsToday: const {},
    );
  }

  /// 서버에 보내고 실패는 남기기만 한다 (다음에 켤 때 [sync] 로 맞춘다)
  void _send(Future<void> Function(PetRepository repo) call, String what) {
    final repo = ref.read(petRepositoryProvider);
    if (repo == null) return;
    unawaited(
      call(repo).catchError((Object e) {
        debugPrint('[pet] $what 서버에 남기지 못했어요: $e');
      }),
    );
  }

  PetState _initial() {
    final now = ref.read(clockProvider)();
    final saved = ref.read(localStoreProvider).read(petStoreKey);
    if (saved != null) {
      try {
        return PetState.fromJson(
          (jsonDecode(saved) as Map).cast<String, Object?>(),
          now,
        );
      } catch (e) {
        debugPrint('[pet] 기기에 남긴 펫을 읽지 못했어요: $e');
      }
    }
    // 서버 지갑을 쓰는 회원은 처음부터 키운다 (시안 예시는 둘러보기·테스트용)
    if (ref.read(walletRepositoryProvider) != null) {
      return PetState(
        name: PetSpecies.dog.petName,
        species: PetSpecies.dog,
        totalFed: 0,
        lastFedAt: now,
        fedToday: 0,
        adoptedAt: now,
      );
    }
    return PetState(
      name: PetSpecies.dog.petName,
      species: PetSpecies.dog,
      // 시안 예시: 3단계 52%
      totalFed: 1008,
      lastFedAt: now.subtract(const Duration(hours: 9)),
      fedToday: 3,
      fedDayBefore: 98,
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
      fedToday: state.fedOn(now) + 1,
      fedDayBefore: state.fedDayBeforeOn(now),
      mealsToday: meal == null ? null : {...state.mealsToday, meal},
      reunitedAt: state.hunger(now) == Hunger.waiting ? now : null,
    );
    return true;
  }

  /// 온보딩 첫 먹이: 지갑 먹이를 쓰지 않고 한 번 준다 (첫 성공 경험)
  void welcomeFeed() {
    _send((r) => r.welcomeFeed(), '첫 먹이');
    final now = ref.read(clockProvider)();
    state = state.copyWith(
      totalFed: state.totalFed + 1,
      lastFedAt: now,
      fedToday: state.fedOn(now) + 1,
      fedDayBefore: state.fedDayBeforeOn(now),
    );
  }

  /// 새 친구를 처음부터 키운다 (도감 졸업 뒤, [PetDexController.startNext] 가 부른다)
  void startOver(PetSpecies species) {
    final now = ref.read(clockProvider)();
    state = PetState(
      name: species.petName,
      species: species,
      totalFed: 0,
      lastFedAt: now,
      fedToday: 0,
      adoptedAt: now,
    );
  }

  void adopt({required PetSpecies species, required String name}) {
    _send((r) => r.choose(species.name), '고른 동물');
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

final todayStepsProvider = Provider<int>(
  (ref) => ref.watch(stepsProvider).steps,
);

/// 오늘 받기를 누른 미션 id (같은 날 다시 켜도 이어진다)
class ClaimedMissions extends Notifier<Set<String>> {
  static const _key = 'missions_claimed';

  @override
  Set<String> build() {
    final saved = ref
        .read(dayStoreProvider)
        .read(_key, ref.read(clockProvider)());
    return saved == null || saved.isEmpty ? {} : saved.split(',').toSet();
  }

  void claim(String id, int food) {
    if (state.contains(id)) return;
    state = {...state, id};
    ref
        .read(dayStoreProvider)
        .write(_key, state.join(','), ref.read(clockProvider)());
    // 지금 미션은 걸음 하나뿐이라 서버에는 걸음 먹이로 받는다
    ref
        .read(walletProvider.notifier)
        .earn(food: food, foodKind: FoodKind.steps);
  }
}

final claimedMissionsProvider = NotifierProvider<ClaimedMissions, Set<String>>(
  ClaimedMissions.new,
);
