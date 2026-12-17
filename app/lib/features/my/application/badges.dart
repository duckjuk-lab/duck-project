import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/emoji.dart';
import '../../pet/application/affection.dart';
import '../../pet/application/pet.dart';
import '../../quiz/application/quiz_series.dart';
import '../../redemption/application/catalog.dart';
import '../../rewards/application/attendance.dart';

/// 업적 배지 (기획서 3-10 배지 진열장, 3-14 업적·배지)
///
/// 개발 제안 (논의 필요):
/// - 배지는 보상 없이 모으는 재미만 준다 (포인트·먹이를 주지 않는다).
/// - 한 번 받은 배지는 연속 출석이 끊겨도 남는다.
/// - 지금은 이미 있는 기록(출석·펫·애정도·퀴즈 시리즈·기프티콘)으로만 판단한다. 서버에 받은 날을 남기는 건 기록 서버 저장과 함께.
enum AchievementBadge {
  firstAttend('첫 출석', '처음 출석했어요', EmojiAsset.spiralCalendar),
  week('일주일 개근', '7일 연속 출석', EmojiAsset.spiralCalendar),
  month('한 달 개근', '30일 연속 출석', EmojiAsset.spiralCalendar),
  growing('쑥쑥 자라는 중', '펫이 3단계가 됐어요', EmojiAsset.bone),
  grown('다 키웠어요', '펫을 끝까지 키웠어요', EmojiAsset.wrappedGift),
  bestFriend('단짝', '애정도 단짝이 됐어요', EmojiAsset.teddyBear),
  quizMaster('강아지 상식 박사', '강아지 상식 10문제를 다 풀었어요', EmojiAsset.redQuestionMark),
  firstGift('첫 기프티콘', '처음으로 기프티콘을 받았어요', EmojiAsset.ticket);

  const AchievementBadge(this.title, this.condition, this.emoji);

  final String title;
  final String condition;
  final EmojiAsset emoji;
}

/// 지금 기록으로 받을 수 있는 배지
Set<AchievementBadge> badgesMet({
  required int streak,
  required bool attendedToday,
  required int petStage,
  required bool petGrown,
  required int affectionLevel,
  required bool quizSeriesDone,
  required bool hasCoupon,
}) => {
  if (streak >= 1 || attendedToday) AchievementBadge.firstAttend,
  if (streak >= 7) AchievementBadge.week,
  if (streak >= 30) AchievementBadge.month,
  if (petStage >= 3) AchievementBadge.growing,
  if (petGrown) AchievementBadge.grown,
  if (affectionLevel >= 3) AchievementBadge.bestFriend,
  if (quizSeriesDone) AchievementBadge.quizMaster,
  if (hasCoupon) AchievementBadge.firstGift,
};

/// 받은 배지. 한 번 받으면 기록이 바뀌어도 남는다.
class BadgeController extends Notifier<Set<AchievementBadge>> {
  @override
  Set<AchievementBadge> build() {
    final attendance = ref.watch(attendanceProvider);
    final pet = ref.watch(petProvider);
    final met = badgesMet(
      streak: attendance.streak,
      attendedToday: attendance.attendedToday,
      petStage: pet.stage,
      petGrown: pet.grown,
      affectionLevel: ref.watch(affectionProvider).level,
      // 시리즈 하나라도 다 풀면
      quizSeriesDone: quizSeriesList.any(
        (s) => ref.watch(quizSeriesProvider(s.id)).solved >= s.questions.length,
      ),
      hasCoupon: ref.watch(couponProvider).coupons.isNotEmpty,
    );
    return {...?stateOrNull, ...met};
  }
}

final badgesProvider = NotifierProvider<BadgeController, Set<AchievementBadge>>(
  BadgeController.new,
);
