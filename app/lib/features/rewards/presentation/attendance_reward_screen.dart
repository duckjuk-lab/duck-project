import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../application/attendance.dart';
import 'feed_now.dart';
import '../../review/presentation/ask_review.dart';
import '../../review/application/review_prompt.dart';
import '../application/rewarded_ad.dart';
import 'watch_ad.dart';
import '../../pet/application/decor_rewards.dart';
import '../../pet/presentation/cheering_pet.dart';

/// 출석 결과 (시안 Reward)
class AttendanceRewardScreen extends ConsumerWidget {
  const AttendanceRewardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    final pet = ref.watch(petProvider);
    final day = attendance.streak;
    final left = attendance.daysToGift;
    final attendanceGift = attendance.giftDoubled
        ? attendanceGiftPoints * 2
        : attendanceGiftPoints;

    return HapticOnShow(
      child: FlowScaffold(
        leading: FlowLeading.close,
        onLeading: () async {
          // 14일 연속 출석 보상을 닫을 때 리뷰를 물을 수 있다 (기획서 3-13)
          if (day == reviewStreakDay) {
            await askReviewIfDue(context, ref, ReviewMoment.streak14);
          }
          if (context.mounted) context.closeFlow();
        },
        body: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s60,
            AppSpace.s20,
            0,
          ),
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.rotate(
                    angle: -10 * math.pi / 180,
                    child: const DuckFootStamp(size: _stampSize),
                  ),
                  const SizedBox(width: AppSpace.s6),
                  Flexible(
                    child: Text(
                      // 광고 보고 지켰으면: "12일 연속을 지켰어요. 오늘로 13일째!"
                      attendance.protectedToday
                          ? '${day - 1}일 연속을 지켰어요. 오늘로 $day일째!'
                          : '$day일째 출석했어요',
                      style: AppText.of(
                        AppFontSize.bodyLarge,
                        weight: W.bold,
                        color: AppColors.primaryStrong,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s16),
              Text(
                attendance.giftToday
                    ? '${attendancePoints + attendanceGift}P 받았어요'
                    : '${attendancePoints}P 받았어요',
                style: AppText.of(
                  AppFontSize.display2,
                  weight: W.heavy,
                  leading: AppLeading.tight,
                ),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                '${pet.name} 먹이도 $attendanceFood개 함께 들어왔어요',
                style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
              ),
              const SizedBox(height: AppSpace.s16),
              const _MonthlyRow(),
              const SizedBox(height: AppSpace.s36),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var d = 1; d <= attendanceCycle; d++) ...[
                      _maybePop(
                        today: d == day,
                        child: AttendanceStamp(
                          size: _dayStampSize,
                          state: d == attendanceCycle
                              ? StampState.gift
                              : d <= day
                              ? StampState.done
                              : StampState.upcoming,
                          upcomingLabel: '$d일',
                          upcomingFontWeight: W.bold,
                        ),
                      ),
                      if (d < attendanceCycle)
                        const SizedBox(width: AppSpace.s8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s14),
              Text(
                attendance.giftToday
                    ? '선물 상자에서 ${attendanceGift}P가 나왔어요'
                    : left <= 0
                    ? '오늘 선물 상자를 열 수 있어요'
                    : '${koreanDays(left)}만 더 오면 선물 상자를 열 수 있어요',
                style: AppText.of(AppFontSize.body, weight: W.semibold),
              ),
              if (attendance.giftToday && !attendance.giftDoubled) ...[
                const SizedBox(height: AppSpace.s12),
                SmallPrimaryButton(
                  label: adLabel('상자 2배 받기'),
                  onTap: () async {
                    final notifier = ref.read(attendanceProvider.notifier);
                    if (!await playRewardedAd(context, ref)) return;
                    if (notifier.doubleGift() && context.mounted) {
                      rewardHaptic();
                      showToast(context, '상자 포인트를 2배로 받았어요');
                    }
                  },
                ),
              ],
              const SizedBox(height: AppSpace.s40),
              Container(
                width: _artWidth,
                height: _artHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.cardLg),
                ),
                child: CheeringPet(
                  species: pet.species,
                  name: pet.name,
                  size: _petEmojiSize,
                ),
              ),
            ],
          ),
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FeedNowCta(),
            const SizedBox(height: AppSpace.s4),
            TextLink(
              '보상 확률 보기',
              onTap: () => context.push(AppRoutes.rewardOdds),
            ),
          ],
        ),
      ),
    );
  }
}

/// 오늘 찍힌 도장만 통통 튀며 나타난다
Widget _maybePop({required bool today, required Widget child}) =>
    today ? PopIn(delay: _popDelay, child: child) : child;

/// 발도장
const _stampSize = 22.0;

/// 날짜별 출석 도장
const _dayStampSize = 40.0;

/// 펫 그림 자리
const _artWidth = 170.0;
const _artHeight = 150.0;
const _petEmojiSize = 132.0;

/// 오늘 도장이 나타나기 전 기다리는 시간
const _popDelay = Duration(milliseconds: 250);

/// 이번 달 출석 n/20일. 20일이 되면 꾸미기 아이템 선물 (기획서 3-11)
class _MonthlyRow extends ConsumerWidget {
  const _MonthlyRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(monthlyAttendanceProvider);
    final gift = m.gift;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s12,
      ),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '이번 달 출석',
                  style: AppText.of(AppFontSize.body, weight: W.bold),
                ),
              ),
              Text(
                '${m.days > monthlyAttendanceGoal ? monthlyAttendanceGoal : m.days} / $monthlyAttendanceGoal일',
                style: AppText.of(
                  AppFontSize.body,
                  weight: W.bold,
                  color: AppColors.primaryStrong,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          ProgressBar(value: (m.days / monthlyAttendanceGoal).clamp(0, 1)),
          const SizedBox(height: AppSpace.s8),
          Text(
            gift != null
                ? '꾸미기 선물로 ${josa(gift.title, '를', '을')} 받았어요'
                : m.reached
                ? '이번 달 선물을 받았어요'
                : '${monthlyAttendanceGoal - m.days}일 더 오면 꾸미기 아이템 선물',
            style: AppText.of(AppFontSize.caption, color: AppColors.sub),
          ),
        ],
      ),
    );
  }
}
