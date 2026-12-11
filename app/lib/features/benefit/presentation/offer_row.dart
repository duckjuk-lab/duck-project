import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/offerwall.dart';

/// 포인트 충전소 한 줄 (혜택 탭·충전소 전체 화면이 함께 쓴다)
class OfferRow extends StatelessWidget {
  const OfferRow({super.key, required this.offer, this.showDivider = true});

  final Offer offer;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return DividedRow(
      // 오퍼월사 SDK·API 연동 전
      onTap: () => showComingSoon(context),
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
                  offer.hint,
                  style: AppText.of(AppFontSize.label, color: AppColors.sub),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  offer.title,
                  style: AppText.of(AppFontSize.subtitle, weight: W.semibold),
                ),
                const SizedBox(height: AppSpace.s2),
                Text(
                  '+${formatPoint(offer.points)}',
                  style: AppText.of(
                    AppFontSize.title4,
                    weight: W.heavy,
                    color: AppColors.primaryStrong,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 그림 타일
const _tileSize = 64.0;
