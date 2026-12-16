import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/attendance.dart';
import '../application/rewarded_ad.dart';
import 'watch_ad.dart';

/// 출석하기 (홈·혜택·먹이 모으기가 함께 쓴다).
/// 어제 쉬어서 연속이 끊겼으면 먼저 "연속을 지킬까요?"를 묻는다 (기획서 3-2).
Future<void> startAttendance(BuildContext context, WidgetRef ref) async {
  final attendance = ref.read(attendanceProvider);
  if (attendance.attendedToday) return;
  final notifier = ref.read(attendanceProvider.notifier);
  if (attendance.brokenStreak == 0) {
    notifier.attend();
    unawaited(context.push(AppRoutes.attendanceReward));
    return;
  }

  final protect = await showAppSheet<bool>(
    context,
    builder: (context) => _ProtectSheet(attendance: attendance),
  );
  if (protect == null || !context.mounted) return;
  // 지키기는 광고를 끝까지 봤을 때만. 못 보면 출석은 아직 안 한 채로 둔다
  if (protect && !await playRewardedAd(context, ref)) return;
  if (!context.mounted) return;
  if (protect ? notifier.protectAndAttend() : notifier.attend()) {
    unawaited(context.push(AppRoutes.attendanceReward));
  }
}

class _ProtectSheet extends ConsumerWidget {
  const _ProtectSheet({required this.attendance});

  final AttendanceState attendance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final days = attendance.brokenStreak;
    final can = attendance.canProtect(now);
    final next = attendance.nextProtectOn(now);
    // 3일 미만이면 지킬 게 없어 다시 시작만 안내한다
    final title = can ? '어제 쉬었어요.\n$days일 연속을 지킬까요?' : '어제 쉬어서\n다시 1일째부터 시작해요';
    final message = can
        ? '광고 1번 보면 연속 일수를 이어 갈 수 있어요. 어제 출석 보상은 받을 수 없어요.'
        : next != null
        ? '연속 지키기는 7일에 한 번이에요. 다음은 ${next.month}월 ${next.day}일부터 쓸 수 있어요.'
        : '연속 $streakProtectMinDays일 이상일 때 광고 보고 지킬 수 있어요.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Center(child: Emoji(EmojiAsset.spiralCalendar, size: _artSize)),
        const SizedBox(height: AppSpace.s16),
        Text(
          title,
          style: AppText.of(
            AppFontSize.title3,
            weight: W.heavy,
            leading: AppLeading.tight,
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          message,
          style: AppText.of(
            AppFontSize.body,
            color: AppColors.sub,
            leading: AppLeading.normal,
          ),
        ),
        const SizedBox(height: AppSpace.s24),
        if (can) ...[
          PrimaryCta(
            label: adLabel('지키기'),
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpace.s6),
          SubtleButton(
            label: '새로 시작하기',
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ] else
          PrimaryCta(
            label: '1일째 출석하기',
            onPressed: () => Navigator.of(context).pop(false),
          ),
      ],
    );
  }
}

/// 달력 그림
const _artSize = 64.0;
