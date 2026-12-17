import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../pet/application/pet.dart';
import '../../quiz/application/quiz.dart';
import '../../rewards/application/mission_box.dart';
import '../../rewards/application/attendance.dart';
import '../../rewards/application/wallet.dart';
import '../../pet/application/decor.dart';
import '../../pet/application/decor_rewards.dart';
import '../../pet/data/decor_repository.dart';
import '../../../core/clock.dart';

/// 오늘 상자에서 나오는 먹이 (지급률 상한을 넘으면 3개로, 기획서 #12)
const todayBoxFood = 5;

/// 오늘 상자에서 나오는 꾸미기 조각
const todayBoxDecorPieces = 1;

/// 오늘 할 일 한 칸
class TodayTask {
  const TodayTask({
    required this.id,
    required this.title,
    required this.done,
    this.current,
    this.goal,
  });

  final String id;
  final String title;
  final bool done;

  /// 횟수를 세는 칸만 (상자 1/3)
  final int? current;
  final int? goal;
}

/// 오늘 할 일 4칸 (기획서 3-5). 걸음 수는 권한이 없어도 채울 수 있게 뺀다.
final todayTasksProvider = Provider<List<TodayTask>>((ref) {
  final attended = ref.watch(attendanceProvider.select((a) => a.attendedToday));
  final ateMeal = ref.watch(petProvider.select((p) => p.mealsToday.isNotEmpty));
  final quizDone = ref.watch(
    quizProvider(QuizKind.daily).select((q) => q.selected != null),
  );
  final boxes = ref.watch(openedBoxesProvider).length;
  return [
    TodayTask(id: 'attend', title: '출석하기', done: attended),
    TodayTask(id: 'meal', title: '밥 시간에 먹이 주기', done: ateMeal),
    TodayTask(id: 'quiz', title: '오늘의 퀴즈 풀기', done: quizDone),
    TodayTask(
      id: 'boxes',
      title: '미션 상자 $todayBoxGoal개 열기',
      done: boxes >= todayBoxGoal,
      current: boxes > todayBoxGoal ? todayBoxGoal : boxes,
      goal: todayBoxGoal,
    ),
  ];
});

/// 끝낸 칸 수
final todayDoneProvider = Provider<int>(
  (ref) => ref.watch(todayTasksProvider).where((t) => t.done).length,
);

/// 오늘 상자를 열었는지. 다 하면 열 수 있고 먹이 [todayBoxFood]개.
class TodayBoxController extends Notifier<bool> {
  /// 오늘 열었는지. 서버가 있으면 서버 기록으로 안다.
  @override
  bool build() {
    if (ref.watch(decorRepositoryProvider) == null) return false;
    final opened = ref.watch(remoteDecorProvider).value?.boxOpenedOn;
    final now = ref.read(clockProvider)();
    return opened != null &&
        opened.year == now.year &&
        opened.month == now.month &&
        opened.day == now.day;
  }

  /// 열 수 있으면 열고 true
  bool open() {
    if (state) return false;
    final tasks = ref.read(todayTasksProvider);
    if (tasks.any((t) => !t.done)) return false;
    // 먹이는 서버가 하루 한 번 준다
    ref
        .read(walletProvider.notifier)
        .earn(food: todayBoxFood, foodKind: FoodKind.todayBox);
    // 꾸미기 조각 1개, 7일 연속이면 아이템 선물 (돈 안 드는 보상)
    ref.read(decorProvider.notifier).addPieces(todayBoxDecorPieces);
    ref.read(todayBoxStreakProvider.notifier).record();
    // 서버도 조각·연속·선물을 함께 센다 (하루 한 번은 서버가 지킨다)
    syncDecor(ref, (repo) => repo.openTodayBox());
    state = true;
    return true;
  }
}

final todayBoxProvider = NotifierProvider<TodayBoxController, bool>(
  TodayBoxController.new,
);
