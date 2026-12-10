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
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s8,
            AppSpace.s20,
            0,
          ),
          child: Column(
            children: [
              Container(
                width: _giftBoxSize,
                height: _giftBoxSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.artLg),
                ),
                child: const PopIn(
                  child: Emoji(EmojiAsset.wrappedGift, size: _giftEmojiSize),
                ),
              ),
              const SizedBox(height: AppSpace.s20),
              Text(
                '보너스 상자를 열었어요',
                style: AppText.of(
                  AppFontSize.bodyLarge,
                  weight: W.bold,
                  color: AppColors.primaryStrong,
                ),
              ),
              const SizedBox(height: AppSpace.s6),
              CountUpText(
                begin: 0,
                value: ad.lastBonus ?? 0,
                format: (v) => '+${v}P',
                style: AppText.of(
                  AppFontSize.hero,
                  weight: W.heavy,
                  leading: AppLeading.display,
                ),
              ),
              const SizedBox(height: AppSpace.s6),
              Text(
                '$petName 먹이 $adFood개도 함께 받았어요',
                style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
              ),
              const SizedBox(height: AppSpace.s20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s16,
                  vertical: AppSpace.s14,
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
                        style: AppText.of(AppFontSize.body, weight: W.bold),
                      ),
                    ),
                    Text(
                      '${ad.watchedToday} / $adDailyLimit',
                      style: AppText.of(AppFontSize.body, weight: W.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '보너스 확률',
                  style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${d.year}년 ${d.month}월 ${d.day}일 기준이에요. 매주 바뀔 수 있어요.',
                  style: AppText.of(AppFontSize.caption, color: AppColors.sub),
                ),
              ),
              const SizedBox(height: AppSpace.s6),
              for (final o in adBonusOdds)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.line)),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: _oddsLabelWidth,
                        child: Text(
                          o.label,
                          style: AppText.of(AppFontSize.body, weight: W.bold),
                        ),
                      ),
                      const SizedBox(width: AppSpace.s10),
                      Expanded(child: ProgressBar(value: o.percent / 100)),
                      const SizedBox(width: AppSpace.s10),
                      SizedBox(
                        width: _oddsPercentWidth,
                        child: Text(
                          '${o.percent}%',
                          textAlign: TextAlign.right,
                          style: AppText.of(AppFontSize.body, weight: W.bold),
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
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                Text(
                  '다음 광고는 ${adCooldown.inMinutes}분 뒤에 볼 수 있어요.',
                  style: AppText.of(AppFontSize.label, color: AppColors.sub),
                ),
                TextLink(
                  '다 되면 알림 받기',
                  weight: W.bold,
                  color: AppColors.primaryStrong,
                  onTap: () => showToast(context, '다시 볼 수 있을 때 알려드릴게요'),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            const FeedNowCta(),
          ],
        ),
      ),
    );
  }
}

/// 선물 상자
const _giftBoxSize = 120.0;
const _giftEmojiSize = 76.0;

/// 확률표 칸 폭
const _oddsLabelWidth = 52.0;
const _oddsPercentWidth = 40.0;
