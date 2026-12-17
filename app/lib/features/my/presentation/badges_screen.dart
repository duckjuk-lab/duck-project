import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../application/badges.dart';

/// 배지 진열장 (기획서 3-10)
class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earned = ref.watch(badgesProvider);
    // 받은 배지 먼저
    final badges = [
      ...AchievementBadge.values.where(earned.contains),
      ...AchievementBadge.values.where((b) => !earned.contains(b)),
    ];

    return FlowScaffold(
      title: '배지 진열장',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s12,
          AppSpace.s20,
          AppSpace.s24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '배지 ${earned.length}/${AchievementBadge.values.length}',
              style: AppText.of(AppFontSize.title3, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              '출석하고 펫을 키우면 배지가 모여요',
              style: AppText.of(AppFontSize.body, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s20),
            LayoutBuilder(
              builder: (context, c) {
                final w = (c.maxWidth - AppSpace.s10 * 2) / 3;
                return Wrap(
                  spacing: AppSpace.s10,
                  runSpacing: AppSpace.s10,
                  children: [
                    for (final b in badges)
                      SizedBox(
                        width: w,
                        child: _BadgeTile(badge: b, earned: earned.contains(b)),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.earned});

  final AchievementBadge badge;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${badge.title}, ${earned ? '받았어요' : '아직'}. ${badge.condition}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s8,
          vertical: AppSpace.s14,
        ),
        decoration: BoxDecoration(
          color: earned ? AppColors.primaryTint : AppColors.bg,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          children: [
            Opacity(
              opacity: earned ? 1 : 0.2,
              child: Emoji(badge.emoji, size: _badgeEmojiSize),
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              badge.title,
              textAlign: TextAlign.center,
              style: AppText.of(
                AppFontSize.label,
                weight: W.heavy,
                color: earned ? AppColors.ink : AppColors.sub,
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              badge.condition,
              textAlign: TextAlign.center,
              style: AppText.of(AppFontSize.caption, color: AppColors.sub),
            ),
          ],
        ),
      ),
    );
  }
}

const _badgeEmojiSize = 44.0;
