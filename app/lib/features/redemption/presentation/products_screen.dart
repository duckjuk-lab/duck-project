import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../rewards/application/wallet.dart';
import '../application/catalog.dart';

enum _Category {
  all('전체', ''),

  /// 지금 포인트로 바로 바꿀 수 있는 것만 (확정안 3-8)
  affordable('바꿀 수 있어요', ''),
  cafe('카페', '카페'),
  store('편의점', '편의점'),
  giftCard('상품권', '상품권');

  const _Category(this.label, this.keyword);
  final String label;
  final String keyword;
}

/// 포인트로 바꿀 수 있는 상품 전체
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key, this.affordableOnly = false});

  /// "지금 바꿀 수 있어요" 필터를 켠 채로 연다 (소멸 전에 바꾸기)
  final bool affordableOnly;

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  late var _category = widget.affordableOnly
      ? _Category.affordable
      : _Category.all;

  @override
  Widget build(BuildContext context) {
    final points = ref.watch(walletProvider.select((w) => w.points));
    final products = sampleProducts
        .where((p) => p.category.contains(_category.keyword))
        .where((p) => _category != _Category.affordable || p.price <= points)
        .toList();

    return FlowScaffold(
      title: '포인트로 교환',
      onLeading: () => context.closeFlow(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s20,
              AppSpace.s4,
              AppSpace.s20,
              AppSpace.s16,
            ),
            child: Text.rich(
              TextSpan(
                text: '지금 ',
                children: [
                  TextSpan(
                    text: formatPoint(points),
                    style: AppText.of(
                      AppFontSize.body,
                      weight: W.heavy,
                      color: AppColors.primaryStrong,
                    ),
                  ),
                  const TextSpan(text: '로 바꿀 수 있어요'),
                ],
              ),
              style: AppText.of(AppFontSize.body, color: AppColors.sub),
            ),
          ),
          ChoiceChipRow<_Category>(
            values: _Category.values,
            selected: _category,
            label: (c) => c.label,
            onSelected: (c) => setState(() => _category = c),
          ),
          const SizedBox(height: AppSpace.s20),
          if (products.isEmpty)
            EmptyState(
              emoji: EmojiAsset.moneyBag,
              title: '아직 바로 바꿀 수 있는 상품이 없어요',
              message: '가장 싼 상품까지 ${formatPoint(_cheapest - points)} 남았어요',
              actionLabel: '포인트 모으러 가기',
              onAction: () => context.go(AppRoutes.benefit),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: LayoutBuilder(
                builder: (context, c) {
                  const gap = 12.0;
                  final w = (c.maxWidth - gap) / 2;
                  return Wrap(
                    spacing: gap,
                    runSpacing: 24,
                    children: [
                      for (final p in products)
                        _ProductCard(
                          product: p,
                          width: w,
                          shortBy: p.price - points,
                        ),
                    ],
                  );
                },
              ),
            ),
          const SizedBox(height: AppSpace.s40),
        ],
      ),
    );
  }
}

/// 가장 싼 상품 가격
int get _cheapest =>
    sampleProducts.map((p) => p.price).reduce((a, b) => a < b ? a : b);

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.width,
    required this.shortBy,
  });

  final Product product;
  final double width;

  /// 0 보다 크면 그만큼 모자람
  final int shortBy;

  @override
  Widget build(BuildContext context) {
    return PlainTap(
      onTap: () => context.push(AppRoutes.exchange(product.id)),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EmojiTile(
              emoji: product.emoji,
              color: product.tile,
              size: width,
              emojiSize: width * 0.56,
              radius: AppRadius.cardSm,
            ),
            const SizedBox(height: AppSpace.s10),
            Text(
              product.category,
              style: AppText.of(AppFontSize.caption, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.of(AppFontSize.body, weight: W.medium),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              formatPoint(product.price),
              style: AppText.of(AppFontSize.title5, weight: W.heavy),
            ),
            if (shortBy > 0)
              Text(
                '${formatPoint(shortBy)} 더 모으면 돼요',
                style: AppText.of(
                  AppFontSize.caption,
                  weight: W.semibold,
                  color: AppColors.sub,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
