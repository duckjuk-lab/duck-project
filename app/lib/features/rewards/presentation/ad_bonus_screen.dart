import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../pet/application/pet.dart';
import '../application/ads.dart';
import 'feed_now.dart';

/// 확률표 기준일 (시안 예시). 실제로는 서버가 확률표와 함께 내려준다.
final _oddsUpdatedOn = DateTime(2026, 12, 8);

/// 광고 시청 후 보너스 상자 결과 (시안 FlowAdBonus)
class AdBonusScreen extends ConsumerWidget {
  const AdBonusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ad = ref.watch(adProvider);
    final petName = ref.watch(petProvider.select((p) => p.name));
    final d = _oddsUpdatedOn;

    return HapticOnShow(
      child: FlowScaffold(
        leading: FlowLeading.close,
        onLeading: () => context.closeFlow(AppRoutes.benefit),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Column(
            children: [
              Container(
                width: 120,
                height: 120,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(32),
                ),
                child: const PopIn(
                  child: Emoji(EmojiAsset.wrappedGift, size: 76),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '보너스 상자를 열었어요',
                style: AppText.of(
                  16,
                  weight: W.bold,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: 6),
              CountUpText(
                begin: 0,
                value: ad.lastBonus ?? 0,
                format: (v) => '+${v}P',
                style: AppText.of(44, weight: W.heavy, lineHeight: 52),
              ),
              const SizedBox(height: 6),
              Text(
                '$petName 먹이 1개도 함께 받았어요',
                style: AppText.of(16, color: AppColors.sub),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(AppRadius.tile),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '오늘 본 광고',
                        style: AppText.of(15, weight: W.bold),
                      ),
                    ),
                    Text(
                      '${ad.watchedToday} / $adDailyLimit',
                      style: AppText.of(15, weight: W.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text('보너스 확률', style: AppText.of(17, weight: W.heavy)),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${d.year}년 ${d.month}월 ${d.day}일 기준이에요. 매주 바뀔 수 있어요.',
                  style: AppText.of(13, color: AppColors.sub),
                ),
              ),
              const SizedBox(height: 6),
              for (final o in adBonusOdds)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.line)),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 52,
                        child: Text(
                          o.label,
                          style: AppText.of(15, weight: W.bold),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: ProgressBar(value: o.percent / 100)),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${o.percent}%',
                          textAlign: TextAlign.right,
                          style: AppText.of(15, weight: W.bold),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(
                text: '다음 광고는 ${adCooldown.inMinutes}분 뒤에 볼 수 있어요. ',
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.baseline,
                    baseline: TextBaseline.alphabetic,
                    child: GestureDetector(
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('다시 볼 수 있을 때 알려드릴게요'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      ),
                      child: Text(
                        '다 되면 알림 받기',
                        style:
                            AppText.of(
                              14,
                              weight: W.bold,
                              color: AppColors.primaryStrong,
                            ).copyWith(
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.primaryStrong,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
              style: AppText.of(14, color: AppColors.sub),
            ),
            const SizedBox(height: 12),
            const FeedNowCta(),
          ],
        ),
      ),
    );
  }
}
