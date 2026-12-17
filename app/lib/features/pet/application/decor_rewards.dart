import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import 'decor.dart';
import '../../rewards/data/attendance_repository.dart';
import '../data/decor_repository.dart';

/// 꾸미기 보상 (기획서 3-5 오늘 상자 7일 연속, 3-11 월간 출석 보상).
/// 포인트·먹이를 새로 주지 않고 꾸미기 아이템으로 준다 (돈 안 드는 보상).

/// 오늘 상자 연속으로 이만큼 열면 아이템 선물
const todayBoxGiftDays = 7;

/// 이번 달 이만큼 출석하면 아이템 선물
const monthlyAttendanceGoal = 20;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 오늘 상자를 며칠 연속 열었는지
class TodayBoxStreak {
  const TodayBoxStreak({this.days = 0, this.lastOpenedOn, this.gift});

  final int days;
  final DateTime? lastOpenedOn;

  /// 오늘 받은 선물 (없으면 null)
  final DecorItem? gift;

  /// 다음 선물까지 남은 날
  int get daysToGift => todayBoxGiftDays - days % todayBoxGiftDays;
}

class TodayBoxStreakController extends Notifier<TodayBoxStreak> {
  /// 서버에 남은 연속 기록 (서버 없이 볼 때는 0일)
  @override
  TodayBoxStreak build() {
    if (ref.watch(decorRepositoryProvider) == null) {
      return const TodayBoxStreak();
    }
    final r = ref.watch(remoteDecorProvider).value;
    return TodayBoxStreak(
      days: r?.boxStreak ?? 0,
      lastOpenedOn: r?.boxOpenedOn,
    );
  }

  /// 오늘 상자를 열었다. 7일째면 아이템을 선물하고 돌려준다.
  DecorItem? record() {
    final now = ref.read(clockProvider)();
    final last = state.lastOpenedOn;
    if (last != null && _sameDay(last, now)) return null;
    final continued =
        last != null && _sameDay(last, now.subtract(const Duration(days: 1)));
    final days = continued ? state.days + 1 : 1;
    final gift = days % todayBoxGiftDays == 0
        ? ref.read(decorProvider.notifier).giftItem()
        : null;
    state = TodayBoxStreak(days: days, lastOpenedOn: now, gift: gift);
    return gift;
  }
}

final todayBoxStreakProvider =
    NotifierProvider<TodayBoxStreakController, TodayBoxStreak>(
      TodayBoxStreakController.new,
    );

/// 이번 달 출석한 날
class MonthlyAttendance {
  const MonthlyAttendance({
    required this.year,
    required this.month,
    this.days = 0,
    this.gift,
    this.giftedOn,
  });

  final int year;
  final int month;
  final int days;

  /// 이번 달 받은 선물
  final DecorItem? gift;
  final DateTime? giftedOn;

  bool get reached => days >= monthlyAttendanceGoal;
}

class MonthlyAttendanceController extends Notifier<MonthlyAttendance> {
  /// 서버에 남은 이번 달 출석 일수. 서버 없이 볼 때는 예시(12일).
  @override
  MonthlyAttendance build() {
    final now = ref.read(clockProvider)();
    if (ref.watch(attendanceRepositoryProvider) == null) {
      return MonthlyAttendance(year: now.year, month: now.month, days: 12);
    }
    final r = ref.watch(remoteAttendanceProvider).value;
    final last = r?.lastDay;
    final thisMonth =
        last != null && last.year == now.year && last.month == now.month;
    return MonthlyAttendance(
      year: now.year,
      month: now.month,
      days: thisMonth ? r!.monthDays : 0,
    );
  }

  /// 출석한 날 한 번. 20일째면 아이템을 선물하고 돌려준다.
  DecorItem? record() {
    final now = ref.read(clockProvider)();
    final same = state.year == now.year && state.month == now.month;
    final days = (same ? state.days : 0) + 1;
    final gift = days == monthlyAttendanceGoal
        ? ref.read(decorProvider.notifier).giftItem()
        : null;
    state = MonthlyAttendance(
      year: now.year,
      month: now.month,
      days: days,
      gift: gift ?? (same ? state.gift : null),
      giftedOn: gift != null ? now : (same ? state.giftedOn : null),
    );
    return gift;
  }
}

final monthlyAttendanceProvider =
    NotifierProvider<MonthlyAttendanceController, MonthlyAttendance>(
      MonthlyAttendanceController.new,
    );
