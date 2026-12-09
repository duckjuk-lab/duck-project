import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../rewards/application/wallet.dart';
import '../application/catalog.dart';

enum _Category {
  all('전체', ''),
  snack('간식', '간식'),
  supplement('영양제', '영양제'),
  toy('장난감', '장난감'),
  gifticon('기프티콘', '기프티콘');

  const _Category(this.label, this.keyword);
  final String label;
  final String keyword;
}

/// 포인트로 바꿀 수 있는 상품 전체
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  var _category = _Category.all;

  @override
  Widget build(BuildContext context) {
    final points = ref.watch(walletProvider.select((w) => w.points));
    final products = sampleProducts
        .where((p) => p.category.contains(_category.keyword))
        .toList();

    return FlowScaffold(
      title: '포인트로 교환',
      onLeading: () => context.closeFlow(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Text.rich(
              TextSpan(
                text: '지금 ',
                children: [
                  TextSpan(
                    text: formatPoint(points),
                    style: AppText.of(
                      15,
                      weight: W.heavy,
                      color: AppColors.primaryStrong,
                    ),
                  ),
                  const TextSpan(text: '로 바꿀 수 있어요'),
                ],
              ),
              style: AppText.of(15, color: AppColors.sub),
            ),
          ),
          ChoiceChipRow<_Category>(
            values: _Category.values,
            selected: _category,
            label: (c) => c.label,
            onSelected: (c) => setState(() => _category = c),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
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
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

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
    return GestureDetector(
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
            const SizedBox(height: 10),
            Text(product.category, style: AppText.of(13, color: AppColors.sub)),
            const SizedBox(height: 2),
            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.of(15, weight: W.medium),
            ),
            const SizedBox(height: 2),
            Text(
              formatPoint(product.price),
              style: AppText.of(18, weight: W.heavy),
            ),
            if (shortBy > 0)
              Text(
                '${formatPoint(shortBy)} 더 모으면 돼요',
                style: AppText.of(13, weight: W.semibold, color: AppColors.sub),
              ),
          ],
        ),
      ),
    );
  }
}
