import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../pet/application/pet.dart';
import '../../quiz/application/quiz.dart';
import 'ads.dart';
import 'attendance.dart';
import 'wallet.dart';
import '../../../core/storage/day_store.dart';

/// 미션 상자 (확정안 2026-12-16): 미션을 하면 상자를 주고, 상자는 보상형 광고를 보면 열린다.
/// 광고가 "따로 보는 것"이 아니라 미션의 마무리가 되게 한다. 미션 기본 보상은 그대로 바로 준다.
///
/// 정한 것 (2026-12-17):
/// - 상자 광고는 "더기 간식 받기" 하루 [adDailyLimit]번과 따로 센다. 상자는 미션으로만 생겨 하루 최대 5개라
///   간식 10번을 먼저 다 써도 상자를 열 수 있다. 하루 전체 광고 안전 상한은 서버 설정값으로 둔다.
/// - 상자에는 5분 대기([adCooldown])를 두지 않고, 상자를 열어도 간식 대기는 그대로다.
enum BoxSource {
  attendance('출석'),
  breakfast('아침밥'),
  lunch('점심밥'),
  dinner('저녁밥'),
  quiz('퀴즈');

  const BoxSource(this.label);

  /// `출석 상자`, `아침밥 상자`
  final String label;

  String get boxName => '$label 상자';

  static BoxSource ofMeal(Meal meal) => switch (meal) {
    Meal.breakfast => breakfast,
    Meal.lunch => lunch,
    Meal.dinner => dinner,
  };
}

/// 오늘 할 일 4번째 칸: 상자 이만큼 열기
const todayBoxGoal = 3;

/// 오늘 연 상자 (자정이 지나면 새로 센다)
class MissionBoxLog {
  const MissionBoxLog({this.day, this.opened = const {}, this.lastBonus});

  final DateTime? day;
  final Set<BoxSource> opened;

  /// 마지막으로 연 상자에서 나온 포인트
  final int? lastBonus;

  bool isToday(DateTime now) {
    final d = day;
    return d != null &&
        d.year == now.year &&
        d.month == now.month &&
        d.day == now.day;
  }

  Set<BoxSource> openedOn(DateTime now) => isToday(now) ? opened : const {};
}

class MissionBoxController extends Notifier<MissionBoxLog> {
  /// 같은 날 다시 켜면 연 상자가 이어진다 (같은 상자를 또 열지 않게)
  @override
  MissionBoxLog build() {
    final now = ref.read(clockProvider)();
    final saved = ref.read(dayStoreProvider).read(_key, now);
    if (saved == null || saved.isEmpty) return const MissionBoxLog();
    return MissionBoxLog(
      day: now,
      opened: {
        for (final n in saved.split(','))
          ...BoxSource.values.where((b) => b.name == n),
      },
    );
  }

  static const _key = 'mission_boxes';

  /// 상자 열기 (광고를 끝까지 본 뒤 부른다). 확률표대로 1~10P + 먹이 [adFood]개.
  /// 오늘 받은 상자가 아니거나 이미 열었으면 null. 실제로는 광고 완료 콜백 → 서버 지급.
  int? open(BoxSource source) {
    final now = ref.read(clockProvider)();
    if (!ref.read(earnedBoxesProvider).contains(source)) return null;
    final opened = state.openedOn(now);
    if (opened.contains(source)) return null;
    final bonus = ref.read(adBonusRollProvider)();
    state = MissionBoxLog(
      day: now,
      opened: {...opened, source},
      lastBonus: bonus,
    );
    ref
        .read(dayStoreProvider)
        .write(_key, [for (final b in state.opened) b.name].join(','), now);
    ref
        .read(walletProvider.notifier)
        .earn(
          points: bonus,
          food: adFood,
          title: PointTitle.missionBox,
          detail: source.boxName,
          foodKind: FoodKind.missionBox,
        );
    return bonus;
  }
}

final missionBoxProvider =
    NotifierProvider<MissionBoxController, MissionBoxLog>(
      MissionBoxController.new,
    );

/// 오늘 받은 상자 (미션을 한 순서: 출석 → 밥 시간 → 퀴즈). 하루 최대 5개.
/// 밥 시간 상자는 그 구간 안에 먹이를 준 끼니마다 하나.
final earnedBoxesProvider = Provider<List<BoxSource>>((ref) {
  final attended = ref.watch(attendanceProvider.select((a) => a.attendedToday));
  final meals = ref.watch(petProvider.select((p) => p.mealsToday));
  final quizDone = ref.watch(
    quizProvider(QuizKind.daily).select((q) => q.selected != null),
  );
  return [
    if (attended) BoxSource.attendance,
    for (final m in Meal.values)
      if (meals.contains(m)) BoxSource.ofMeal(m),
    if (quizDone) BoxSource.quiz,
  ];
});

/// 오늘 연 상자
final openedBoxesProvider = Provider<Set<BoxSource>>((ref) {
  final now = ref.watch(clockProvider)();
  return ref.watch(missionBoxProvider).openedOn(now);
});

/// 아직 안 연 상자 (그날 자정까지 보관)
final unopenedBoxesProvider = Provider<List<BoxSource>>((ref) {
  final opened = ref.watch(openedBoxesProvider);
  return [
    for (final b in ref.watch(earnedBoxesProvider))
      if (!opened.contains(b)) b,
  ];
});
