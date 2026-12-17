import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/offerwall.dart';
import 'offer_sheets.dart';

/// 포인트 충전소 한 줄 (혜택 탭·충전소 전체 화면이 함께 쓴다). 누르면 상세 시트.
class OfferRow extends ConsumerWidget {
  const OfferRow({super.key, required this.offer, this.showDivider = true});

  final Offer offer;
  final bool showDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(
      offerwallProvider.select((s) => s.participationOf(offer.id)?.status),
    );
    final saved = ref.watch(
      offerwallProvider.select((s) => s.isSaved(offer.id)),
    );

    return DividedRow(
      onTap: () => showOfferDetail(context, offer),
      showDivider: showDivider,
      child: Row(
        children: [
          EmojiTile(
            emoji: offer.emoji,
            color: offer.tile,
            size: _tileSize,
            emojiSize: 40,
            radius: AppRadius.tile,
          ),
          const SizedBox(width: AppSpace.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // 광고주 미션이라 광고임을 밝힌다
                  '광고 · ${offer.hint}',
                  style: AppText.of(AppFontSize.label, color: AppColors.sub),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  offer.title,
                  style: AppText.of(AppFontSize.subtitle, weight: W.semibold),
                ),
                const SizedBox(height: AppSpace.s4),
                Wrap(
                  spacing: AppSpace.s6,
                  runSpacing: AppSpace.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '+${formatPoint(offer.points)}',
                      style: AppText.of(
                        AppFontSize.title4,
                        weight: W.heavy,
                        color: status == null
                            ? AppColors.primaryStrong
                            : AppColors.sub,
                      ),
                    ),
                    if (status != null)
                      OfferBadge(
                        label: status.label,
                        color: AppColors.primarySoft,
                        textColor: AppColors.primaryStrong,
                      )
                    else ...[
                      if (saved)
                        const OfferBadge(
                          label: '찜',
                          color: AppColors.affectionTint,
                          textColor: AppColors.affection,
                        ),
                      OfferBadge(label: offer.minutesLabel),
                      if (offer.isNew)
                        const OfferBadge(
                          label: 'NEW',
                          color: AppColors.rightTint,
                          textColor: AppColors.rightText,
                        ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 작은 상태 표시 (소요 시간, NEW, 확인 중)
class OfferBadge extends StatelessWidget {
  const OfferBadge({
    super.key,
    required this.label,
    this.color = AppColors.bg,
    this.textColor = AppColors.sub,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s6,
        vertical: AppSpace.s2,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.checkbox),
      ),
      child: Text(
        label,
        style: AppText.of(
          AppFontSize.caption2,
          weight: W.bold,
          color: textColor,
        ),
      ),
    );
  }
}

/// 그림 타일
const _tileSize = 64.0;
