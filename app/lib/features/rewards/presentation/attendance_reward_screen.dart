import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../application/attendance.dart';
import 'feed_now.dart';

/// 출석 결과 (시안 Reward)
class AttendanceRewardScreen extends ConsumerWidget {
  const AttendanceRewardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    final pet = ref.watch(petProvider);
    final day = attendance.streak;
    final left = attendance.daysToGift;

    return HapticOnShow(
      child: FlowScaffold(
        leading: FlowLeading.close,
        onLeading: () => context.closeFlow(),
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
                    child: const DuckFootStamp(size: 22),
                  ),
                  const SizedBox(width: AppSpace.s6),
                  Text(
                    '$day일째 출석했어요',
                    style: AppText.of(
                      AppFontSize.bodyLarge,
                      weight: W.bold,
                      color: AppColors.primaryStrong,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s16),
              Text(
                '${attendancePoints}P 받았어요',
                style: AppText.of(
                  AppFontSize.display2,
                  weight: W.heavy,
                  lineHeight: 38,
                ),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                '${pet.name} 먹이도 1개 함께 들어왔어요',
                style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
              ),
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
                          size: 40,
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
                left <= 0
                    ? '오늘 선물 상자를 열 수 있어요'
                    : '${koreanDays(left)}만 더 오면 선물 상자를 열 수 있어요',
                style: AppText.of(AppFontSize.body, weight: W.semibold),
              ),
              const SizedBox(height: AppSpace.s40),
              Container(
                width: 170,
                height: 150,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.cardLg),
                ),
                child: Emoji(
                  pet.species.face,
                  size: 132,
                  semanticLabel: pet.name,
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
            TextLink('보상 확률 보기', onTap: () => showComingSoon(context)),
          ],
        ),
      ),
    );
  }
}

/// 오늘 찍힌 도장만 통통 튀며 나타난다
Widget _maybePop({required bool today, required Widget child}) => today
    ? PopIn(delay: const Duration(milliseconds: 250), child: child)
    : child;
