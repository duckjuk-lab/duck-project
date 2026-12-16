/// 펫이 하는 말 (확정안 부록 "펫 문구 초안": 밥 시간 대사 18개 + 펫 소식 60개).
///
/// 펫이 직접 말하는 해요체, 25자 안팎. 펫 소식은 끝에 종별 끝맺음(`멍!` `냥` `꽥!`)을 붙이고
/// 밥 시간 대사에는 붙이지 않는다. 초안이라 확정되면 여기만 바꾼다. 운영 문구는 서버로 옮긴다.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../rewards/application/attendance.dart';
import '../../today/application/today_tasks.dart';
import 'pet.dart';

// ── 밥 시간 대사 ───────────────────────────────────────────

/// 밥 시간에 처음 먹었을 때 (끼니마다 5개, 날마다 돌아가며)
const mealFedLines = {
  Meal.breakfast: [
    '아침밥 최고예요!',
    '눈 뜨자마자 밥이라니, 행복해요',
    '아침 먹으니 기운이 나요',
    '좋은 아침이에요! 오늘도 같이 해요',
    '오늘 하루도 힘내 볼게요',
  ],
  Meal.lunch: [
    '점심 먹으니 힘이 나요',
    '딱 배고플 때 와 줬네요',
    '점심 먹고 낮잠 자도 돼요?',
    '오후도 신나게 놀 수 있겠어요',
    '너무 맛있어서 그릇까지 싹싹 먹었어요',
  ],
  Meal.dinner: [
    '저녁 먹고 졸려요…',
    '오늘 하루 고마웠어요',
    '배부르니까 기분이 몽글몽글해요',
    '저녁밥이 제일 맛있어요',
    '내일 아침에 또 만나요',
  ],
};

/// 밥 시간을 놓친 뒤 처음 먹었을 때 (끼니마다 1개)
const mealMissedLines = {
  Meal.breakfast: '아침을 기다렸어요. 그래도 와 줘서 좋아요',
  Meal.lunch: '점심을 기다렸어요. 지금이라도 고마워요',
  Meal.dinner: '저녁을 기다렸어요. 같이 먹으니 좋아요',
};

/// 2026-01-01 부터 센 날짜 (날마다 바뀌고 하루 안에서는 같은 순서에 쓴다)
int _dayIndex(DateTime now) =>
    DateTime(now.year, now.month, now.day).difference(DateTime(2026)).inDays;

/// 오늘 이 끼니에 처음 먹었을 때 대사
String mealFedLine(Meal meal, DateTime now) {
  final lines = mealFedLines[meal]!;
  return lines[_dayIndex(now) % lines.length];
}

/// 먹이를 준 순간 놓친 끼니 대사를 할지. [before] 는 이번 먹이 직전 상태.
/// 오늘 이미 끝난 밥 시간 중 안 먹은 끼니가 있고, 그 끼니가 끝난 뒤 처음 먹는 거면 그 끼니.
Meal? missedMealOnFeed(PetState before, DateTime now) {
  for (final m in Meal.values.reversed) {
    if (now.hour < m.endHour || before.mealsToday.contains(m)) continue;
    final end = DateTime(now.year, now.month, now.day, m.endHour);
    return before.lastFedAt.isBefore(end) ? m : null;
  }
  return null;
}

// ── 펫 소식 ───────────────────────────────────────────────

/// 성장 단계별 일상 (단계마다 8개)
const petDailyLines = [
  [
    '세상이 다 신기해요',
    '오늘 처음으로 혼자 걸었어요',
    '잠이 너무 많아요',
    '작은 소리에도 깜짝 놀랐어요',
    '포근한 담요를 찾았어요',
    '하품하다가 잠들 뻔했어요',
    '먹이 냄새만 맡아도 신나요',
    '이름을 불러 주면 좋아요',
  ],
  [
    '방 구석구석 탐험 중이에요',
    '공을 굴려 봤는데 재밌어요',
    '이가 간질간질해요',
    '오늘은 조금 더 높이 뛰었어요',
    '창밖으로 새가 지나갔어요',
    '장난치다가 쿠션을 넘어뜨렸어요',
    '새로운 냄새를 발견했어요',
    '혼자서도 잘 놀 수 있어요',
  ],
  [
    '오늘은 숨바꼭질하고 싶어요',
    '친구가 생기면 좋겠어요',
    '산책 가는 상상을 했어요',
    '새 장난감이 갖고 싶어요',
    '어제보다 키가 큰 것 같아요',
    '낮잠 자리를 바꿔 봤어요',
    '노래를 들으면 몸이 들썩여요',
    '오늘 하루도 기대돼요',
  ],
  [
    '혼자 생각하는 시간이 좋아요',
    '거울 속 제가 좀 멋있어졌어요',
    '오늘은 조금 늦잠 자고 싶어요',
    '바람 냄새가 달라졌어요',
    '새로운 걸 배워 보고 싶어요',
    '같이 있어 주는 게 제일 좋아요',
    '오늘은 기분이 좀 들떠요',
    '다 크면 뭐가 될까요?',
  ],
  [
    '이제 다 컸어요, 든든하죠?',
    '그동안 챙겨 줘서 고마워요',
    '창가에서 햇볕 쬐는 게 좋아요',
    '오늘은 느긋하게 쉬고 싶어요',
    '처음 만난 날이 생각나요',
    '같이 보낸 날을 세어 봤어요',
    '조금만 더 크면 선물을 드릴게요',
    '오늘도 곁에 있어 줘서 좋아요',
  ],
];

/// 펫 소식을 고를 때 보는 오늘 상황
class PetNewsContext {
  const PetNewsContext({
    required this.now,
    this.streak = 0,
    this.tasksDone = 0,
    this.boxOpened = false,
  });

  final DateTime now;

  /// 연속 출석 일수
  final int streak;

  /// 오늘 할 일 끝낸 칸 (0~4)
  final int tasksDone;

  /// 오늘 상자를 열었는지
  final bool boxOpened;
}

/// 지금 맞는 펫 소식 후보, 보여 줄 순서대로 (끝맺음 붙임).
/// 상황 문구(맞는 것만)가 먼저, 그 뒤에 단계별 일상 8개 (날마다 시작 위치가 바뀐다).
List<String> petNewsCandidates(PetState pet, PetNewsContext c) {
  final now = c.now;
  final hunger = pet.hunger(now);
  final stageAtDayStart =
      pet.grown && pet.totalFed - pet.fedToday >= petGrowFood
      ? petStages
      : (pet.totalFed - pet.fedToday) ~/ foodPerStage + 1;
  final meal = Meal.at(now);
  final weekend =
      now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;

  final situations = [
    if (pet.stage > stageAtDayStart) '저 한 단계 컸어요!',
    if (pet.daysTogether(now) == 100) '함께한 지 100일이에요',
    if (c.streak == 30) '한 달이나 함께했어요',
    if (c.streak == 7) '일주일 내내 와 줬네요',
    if (pet.reunitedOn(now)) '다시 만나서 반가워요',
    if (hunger == Hunger.waiting) '오래 기다렸어요. 보고 싶었어요',
    if (c.boxOpened) '상자 선물 고마워요',
    if (c.tasksDone == 3) '오늘 상자까지 한 칸 남았어요',
    if (!pet.grown && pet.totalFed >= 1900) '곧 선물을 드릴 수 있어요',
    if (pet.stage < petStages && pet.foodToNextStage <= 50) '조금만 더 먹으면 클 것 같아요',
    if (meal == Meal.breakfast && !pet.mealsToday.contains(Meal.breakfast))
      '지금 아침밥 시간이에요',
    if (now.hour == Meal.lunch.startHour - 1) '곧 점심시간이에요',
    if (meal == Meal.dinner && !pet.mealsToday.contains(Meal.dinner))
      '저녁밥 기다리고 있어요',
    if (now.hour >= 21) '졸려요, 내일 봐요',
    if (now.hour < 6) '이 시간엔 자고 있었어요',
    if (hunger == Hunger.hungry) '배가 꼬르륵거려요',
    if (c.tasksDone == 0) '오늘은 뭐 하고 놀까요?',
    if (weekend) '주말이라 느긋해요',
    if (hunger == Hunger.peckish) '슬슬 출출해요',
    if (hunger == Hunger.full) '배가 빵빵해요',
  ];
  final daily = petDailyLines[pet.stage - 1];
  final start = _dayIndex(now) % daily.length;
  final cry = pet.species.cry;
  return [
    for (final s in situations) '$s $cry',
    for (var i = 0; i < daily.length; i++)
      '${daily[(start + i) % daily.length]} $cry',
  ];
}

/// 오늘 보여 준 펫 소식 (같은 날 같은 문구는 다시 안 나온다)
class PetNewsLog {
  const PetNewsLog({this.day, this.current, this.shown = const {}});

  /// 기록한 날 (자정이 지나면 새로 센다)
  final DateTime? day;

  /// 지금 보여 주는 문구
  final String? current;

  /// 오늘 보여 준 문구
  final Set<String> shown;

  bool isToday(DateTime now) {
    final d = day;
    return d != null &&
        d.year == now.year &&
        d.month == now.month &&
        d.day == now.day;
  }
}

/// 후보 중 보여 줄 한 줄. 지금 문구가 아직 맞으면 그대로 두고(자꾸 바뀌지 않게),
/// 아니면 오늘 아직 안 보여 준 것 중 첫 번째. 다 보여 줬으면 첫 후보.
String pickPetNews(List<String> candidates, PetNewsLog log, DateTime now) {
  final today = log.isToday(now);
  if (today && candidates.contains(log.current)) return log.current!;
  final shown = today ? log.shown : const <String>{};
  return candidates.firstWhere(
    (c) => !shown.contains(c),
    orElse: () => candidates.first,
  );
}

class PetNewsLogController extends Notifier<PetNewsLog> {
  @override
  PetNewsLog build() => const PetNewsLog();

  /// 지금 보여 준 문구를 적는다
  void record(String line) {
    final now = ref.read(clockProvider)();
    final shown = state.isToday(now) ? state.shown : const <String>{};
    if (state.isToday(now) && state.current == line) return;
    state = PetNewsLog(day: now, current: line, shown: {...shown, line});
  }
}

/// 기기 안에서만 기억한다 (앱을 다시 켜면 새로 센다). 서버 연동 때 옮길지 정한다.
final petNewsLogProvider = NotifierProvider<PetNewsLogController, PetNewsLog>(
  PetNewsLogController.new,
);

/// 지금 보여 줄 펫 소식 한 줄 (홈·펫 탭이 같은 줄을 쓴다)
final petNewsProvider = Provider<String>((ref) {
  final pet = ref.watch(petProvider);
  final now = ref.watch(clockProvider)();
  final candidates = petNewsCandidates(
    pet,
    PetNewsContext(
      now: now,
      streak: ref.watch(attendanceProvider.select((a) => a.streak)),
      tasksDone: ref.watch(todayDoneProvider),
      boxOpened: ref.watch(todayBoxProvider),
    ),
  );
  return pickPetNews(candidates, ref.watch(petNewsLogProvider), now);
});
