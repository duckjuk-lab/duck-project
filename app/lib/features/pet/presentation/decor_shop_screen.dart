import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../application/decor.dart';
import '../application/pet.dart';

/// 꾸미기 상점 (기획서 3-2): 꾸미기 조각으로 사고, 산 것은 걸치거나 벗는다.
class DecorShopScreen extends ConsumerWidget {
  const DecorShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decor = ref.watch(decorProvider);
    return FlowScaffold(
      title: '펫 꾸미기',
      onLeading: () => context.closeFlow(AppRoutes.pet),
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
            Container(
              padding: const EdgeInsets.all(AppSpace.cardPad),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: TitleSub(
                title: '가진 꾸미기 조각 ${decor.pieces}개',
                sub: '오늘 상자를 열 때마다 1개씩 모여요.\n7일 연속 열거나 이번 달 20일 출석하면 아이템 선물',
                titleStyle: AppText.of(AppFontSize.title4, weight: W.heavy),
                gap: AppSpace.s4,
              ),
            ),
            for (final slot in DecorSlot.values) ...[
              const SizedBox(height: AppSpace.s24),
              Text(
                slot.label,
                style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
              ),
              const SizedBox(height: AppSpace.s10),
              for (final item in DecorItem.values.where((i) => i.slot == slot))
                DecorRow(item: item),
            ],
          ],
        ),
      ),
    );
  }
}

/// 아이템 한 줄: 그림 · 이름 · 값 또는 상태 · 버튼
class DecorRow extends ConsumerWidget {
  const DecorRow({super.key, required this.item});

  final DecorItem item;

  Future<void> _buy(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmSheet(
      context,
      leading: EmojiTile(
        emoji: item.emoji,
        color: item.tile,
        size: AppSize.listThumb,
        emojiSize: 40,
        radius: AppRadius.tile,
      ),
      title: '${josaRo(item.title)} 꾸밀까요?',
      message: '꾸미기 조각 ${item.price}개를 써요. 사면 바로 걸쳐요.',
      confirmLabel: '조각 ${item.price}개로 사기',
    );
    if (!ok || !context.mounted) return;
    if (ref.read(decorProvider.notifier).buy(item)) {
      final name = ref.read(petProvider).name;
      showToast(
        context,
        '${josa(name, '가', '이')} ${josa(item.title, '를', '을')} 마음에 들어 해요',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decor = ref.watch(decorProvider);
    final owned = decor.owned.contains(item);
    final on = decor.isEquipped(item);
    final enough = decor.pieces >= item.price;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
      child: Row(
        children: [
          EmojiTile(
            emoji: item.emoji,
            color: item.tile,
            size: AppSize.listThumb,
            emojiSize: 40,
            radius: AppRadius.tile,
          ),
          const SizedBox(width: AppSpace.s14),
          Expanded(
            child: TitleSub(
              title: item.title,
              sub: on
                  ? '걸치고 있어요'
                  : owned
                  ? '가지고 있어요'
                  : '꾸미기 조각 ${item.price}개',
              titleStyle: AppText.of(AppFontSize.subtitle, weight: W.bold),
              gap: AppSpace.s2,
            ),
          ),
          if (owned)
            SmallPrimaryButton(
              label: on ? '벗기' : '걸치기',
              muted: on,
              onTap: () => ref.read(decorProvider.notifier).toggleEquip(item),
            )
          else
            SmallPrimaryButton(
              label: enough ? '사기' : '모자라요',
              muted: !enough,
              onTap: enough
                  ? () => _buy(context, ref)
                  : () => showToast(
                      context,
                      '조각 ${item.price - decor.pieces}개가 더 필요해요. 오늘 상자를 열어 보세요',
                    ),
            ),
        ],
      ),
    );
  }
}
