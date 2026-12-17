import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/today_tasks.dart';
import '../../rewards/presentation/mission_box_sheet.dart';
import '../../pet/application/decor_rewards.dart';
import '../../../core/korean.dart';

/// 오늘 상자 열기 (다 했을 때). 홈·펫 탭이 함께 쓴다.
void openTodayBox(BuildContext context, WidgetRef ref) {
  if (!ref.read(todayBoxProvider.notifier).open()) return;
  rewardHaptic();
  final gift = ref.read(todayBoxStreakProvider).gift;
  showToast(
    context,
    gift != null
        ? '$todayBoxGiftDays일 연속! 먹이 $todayBoxFood개와 ${josa(gift.title, '를', '을')} 받았어요'
        : '먹이 $todayBoxFood개와 꾸미기 조각 $todayBoxDecorPieces개를 받았어요. 내일 또 만나요!',
  );
}

/// 홈 "오늘 할 일 2/4" 카드. 누르면 펫 탭 목록으로.
class TodayTasksCard extends ConsumerWidget {
  const TodayTasksCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(todayTasksProvider);
    final done = ref.watch(todayDoneProvider);
    final opened = ref.watch(todayBoxProvider);
    final all = done == tasks.length;

    return Pressable(
      onTap: () => context.go(AppRoutes.pet),
      color: AppColors.surface,
      radius: AppRadius.cardLg,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.cardPad,
        AppSpace.s18,
        AppSpace.cardPad,
        AppSpace.s18,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpace.s8,
                  runSpacing: AppSpace.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '오늘 할 일 $done/${tasks.length}',
                      style: AppText.of(AppFontSize.title4, weight: W.heavy),
                    ),
                    const MissionBoxBadge(),
                  ],
                ),
                const SizedBox(height: AppSpace.s4),
                Text(
                  opened
                      ? '오늘 상자를 열었어요. 내일 또 만나요!'
                      : all
                      ? '다 했어요! 오늘 상자를 열어 보세요'
                      : '다 하면 오늘 상자에서 먹이 $todayBoxFood개',
                  style: AppText.of(AppFontSize.label, color: AppColors.sub),
                ),
                const SizedBox(height: AppSpace.s10),
                ProgressBar(value: done / tasks.length),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s16),
          if (all && !opened)
            SmallPrimaryButton(
              label: '상자 열기',
              onTap: () => openTodayBox(context, ref),
            )
          else
            const Emoji(EmojiAsset.wrappedGift, size: _boxEmojiSize),
        ],
      ),
    );
  }
}

/// 펫 탭 "오늘 할 일" 목록 + 오늘 상자
class TodayTaskList extends ConsumerWidget {
  const TodayTaskList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(todayTasksProvider);
    final done = ref.watch(todayDoneProvider);
    final opened = ref.watch(todayBoxProvider);
    final all = done == tasks.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final t in tasks)
          Container(
            constraints: const BoxConstraints(minHeight: kMinTapSize),
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Semantics(
              label: '${t.title}, ${t.done ? '완료' : '아직'}',
              excludeSemantics: true,
              child: Row(
                children: [
                  _Check(done: t.done),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Text(
                      t.title,
                      style: AppText.of(
                        AppFontSize.bodyLarge,
                        weight: W.bold,
                        color: t.done ? AppColors.sub : AppColors.ink,
                      ),
                    ),
                  ),
                  if (t.id == 'boxes') ...[
                    const MissionBoxBadge(),
                    const SizedBox(width: AppSpace.s8),
                  ],
                  if (t.goal != null)
                    Text(
                      '${t.current}/${t.goal}',
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.bold,
                        color: AppColors.sub,
                      ),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: AppSpace.s16),
        Container(
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: all && !opened ? AppColors.primaryTint : AppColors.bg,
            borderRadius: BorderRadius.circular(AppRadius.cardSm),
          ),
          child: Row(
            children: [
              const Emoji(EmojiAsset.wrappedGift, size: _boxEmojiSize),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: TitleSub(
                  title: opened ? '오늘 상자를 열었어요' : '오늘 상자',
                  sub: opened ? '내일 또 만나요!' : '4개를 다 하면 먹이 $todayBoxFood개',
                ),
              ),
              if (all && !opened)
                SmallPrimaryButton(
                  label: '열기',
                  onTap: () => openTodayBox(context, ref),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _checkSize,
      height: _checkSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? AppColors.primary : AppColors.surface,
        border: done
            ? null
            : Border.all(color: AppColors.borderSoft, width: _checkBorder),
      ),
      child: done
          ? const Center(
              child: AppIcon(
                AppIconData.check,
                size: AppIconSize.sm,
                color: AppColors.onPrimary,
                strokeWidth: AppIconStroke.bold,
              ),
            )
          : null,
    );
  }
}

/// 상자 그림
const _boxEmojiSize = 40.0;

/// 완료 동그라미
const _checkSize = 24.0;
const _checkBorder = 2.0;
