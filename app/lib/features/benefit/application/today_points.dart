import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../quiz/application/quiz.dart';
import '../../rewards/application/ads.dart';
import '../../rewards/application/attendance.dart';

/// 광고 보너스 1회 기대값 (확률표 기준, 반올림)
int get adBonusExpected =>
    (adBonusOdds.fold(0, (s, o) => s + o.points * o.percent) / 100).round();

/// 오늘 더 받을 수 있는 포인트 (혜택 탭 맨 위 요약, 확정안 3-3).
/// 출석·퀴즈 2개·광고 보너스 남은 횟수만 센다. 광고 보너스는 랜덤이라 기대값으로 잡아 "약"을 붙인다.
/// 충전소는 미션마다 크기가 달라 따로 보여 준다.
final todayLeftPointsProvider = Provider<int>((ref) {
  final attended = ref.watch(attendanceProvider.select((a) => a.attendedToday));
  final ads = ref.watch(adProvider.select((a) => a.watchedToday));
  var left = attended ? 0 : attendancePoints;
  for (final kind in QuizKind.values) {
    final done = ref.watch(
      quizProvider(kind).select((q) => q.selected != null),
    );
    if (!done) left += quizPoints;
  }
  final adsLeft = (adDailyLimit - ads).clamp(0, adDailyLimit);
  return left + adsLeft * adBonusExpected;
});
