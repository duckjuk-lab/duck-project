import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../rewards/application/reward_rules.dart';
import '../application/pet.dart';

/// 먹이 2,000개를 다 줘서 펫이 다 자란 순간. 기프티콘은 서버가 자동으로 보낸다.
class PetGrownScreen extends ConsumerWidget {
  const PetGrownScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pet = ref.watch(petProvider);

    return HapticOnShow(
      child: FlowScaffold(
        leading: FlowLeading.close,
        onLeading: () => context.closeFlow(AppRoutes.pet),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s40,
            AppSpace.s20,
            0,
          ),
          child: Column(
            children: [
              PopIn(
                child: Container(
                  width: _artSize,
                  height: _artSize,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: Emoji(
                    pet.species.face,
                    size: _petEmojiSize,
                    semanticLabel: pet.name,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s24),
              Semantics(
                header: true,
                child: Text(
                  '${josa(pet.name, '가', '이')} 다 자랐어요',
                  textAlign: TextAlign.center,
                  style: AppText.of(AppFontSize.headline2, weight: W.heavy),
                ),
              ),
              const SizedBox(height: AppSpace.s8),
              Text(
                keepAll(
                  '먹이 ${formatNumber(petGrowFood)}개를 모두 먹었어요. 그동안 고마웠어요!',
                ),
                textAlign: TextAlign.center,
                style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
              ),
              const SizedBox(height: AppSpace.s32),
              Container(
                padding: const EdgeInsets.all(AppSpace.cardPad),
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Row(
                  children: [
                    const EmojiTile(
                      emoji: EmojiAsset.wrappedGift,
                      color: AppColors.surface,
                      size: _giftTileSize,
                      emojiSize: 32,
                      radius: AppRadius.tile,
                    ),
                    const SizedBox(width: AppSpace.s14),
                    Expanded(
                      child: TitleSub(
                        title: '${formatNumber(petGiftWon)}원 기프티콘',
                        sub: '3영업일 안에 기프티콘함으로 보내 드려요',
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
            PrimaryCta(
              label: '기프티콘함 보기',
              onPressed: () => context.go(AppRoutes.coupons),
            ),
            const SizedBox(height: AppSpace.s4),
            TextLink(
              '${pet.name}에게 돌아가기',
              onTap: () => context.go(AppRoutes.pet),
            ),
          ],
        ),
      ),
    );
  }
}

/// 펫 그림
const _artSize = 168.0;
const _petEmojiSize = 120.0;

/// 기프티콘 타일
const _giftTileSize = 56.0;
