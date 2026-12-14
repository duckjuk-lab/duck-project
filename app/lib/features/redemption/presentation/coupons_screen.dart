import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/catalog.dart';

enum _CouponTab {
  usable('사용 가능'),
  used('사용 완료'),
  expired('만료');

  const _CouponTab(this.label);
  final String label;
}

/// 기프티콘함: 교환한 기프티콘 목록
class CouponsScreen extends ConsumerStatefulWidget {
  const CouponsScreen({super.key});

  @override
  ConsumerState<CouponsScreen> createState() => _CouponsScreenState();
}

class _CouponsScreenState extends ConsumerState<CouponsScreen> {
  var _tab = _CouponTab.usable;

  @override
  Widget build(BuildContext context) {
    final coupons = ref.watch(couponProvider.select((c) => c.coupons));
    final now = ref.watch(clockProvider)();
    bool inTab(Coupon c, _CouponTab tab) => switch (tab) {
      _CouponTab.usable => !c.used && !c.expired(now),
      _CouponTab.used => c.used,
      _CouponTab.expired => c.expired(now),
    };
    final filtered = coupons.where((c) => inTab(c, _tab));
    // 쓸 수 있는 것은 만료가 가까운 것부터
    final shown = _tab == _CouponTab.usable
        ? sortByExpiry(filtered)
        : filtered.toList();
    final usableCount = coupons
        .where((c) => inTab(c, _CouponTab.usable))
        .length;

    return FlowScaffold(
      title: '기프티콘함',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.s8),
          ChoiceChipRow<_CouponTab>(
            values: _CouponTab.values,
            selected: _tab,
            label: (t) => t == _CouponTab.usable && usableCount > 0
                ? '${t.label} $usableCount'
                : t.label,
            onSelected: (t) => setState(() => _tab = t),
          ),
          const SizedBox(height: AppSpace.s8),
          if (shown.isEmpty)
            _tab == _CouponTab.usable
                ? EmptyState(
                    emoji: EmojiAsset.ticket,
                    title: '쓸 수 있는 기프티콘이 없어요',
                    message: '포인트로 교환하면 여기에 모여요',
                    actionLabel: '교환하러 가기',
                    onAction: () => context.push(AppRoutes.products),
                  )
                : EmptyState(
                    emoji: EmojiAsset.ticket,
                    title: _tab == _CouponTab.used
                        ? '다 쓴 기프티콘이 없어요'
                        : '만료된 기프티콘이 없어요',
                  )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: Column(
                children: [
                  for (final c in shown)
                    DividedRow(
                      onTap: () => context.push(AppRoutes.coupon(c.id)),
                      showDivider: c != shown.last,
                      child: Opacity(
                        opacity: c.used || c.expired(now) ? 0.5 : 1,
                        child: Row(
                          children: [
                            EmojiTile(
                              emoji: c.product.emoji,
                              color: c.product.tile,
                              size: AppSize.listThumb,
                              emojiSize: 44,
                              radius: AppRadius.button,
                            ),
                            const SizedBox(width: AppSpace.s16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.product.brand,
                                    style: AppText.of(
                                      AppFontSize.label,
                                      color: AppColors.sub,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.s2),
                                  Text(
                                    c.product.name,
                                    style: AppText.of(
                                      AppFontSize.subtitle,
                                      weight: W.semibold,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.s2),
                                  Row(
                                    children: [
                                      if (c.expiringSoon(now)) ...[
                                        _DdayBadge(days: c.daysLeft(now)),
                                        const SizedBox(width: AppSpace.s6),
                                      ],
                                      Flexible(
                                        child: Text(
                                          c.used
                                              ? '사용 완료'
                                              : c.expired(now)
                                              ? '만료됐어요 · ${c.validUntil.year}.${c.validUntil.month}.${c.validUntil.day}'
                                              : '${c.validUntil.year}.${c.validUntil.month}.${c.validUntil.day}까지',
                                          style: AppText.of(
                                            AppFontSize.label,
                                            weight: W.bold,
                                            color: c.used || c.expired(now)
                                                ? AppColors.sub
                                                : c.expiringSoon(now)
                                                ? AppColors.wrongText
                                                : AppColors.primaryStrong,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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

/// 곧 만료되는 기프티콘 배지 (D-3, 오늘이면 D-DAY)
class _DdayBadge extends StatelessWidget {
  const _DdayBadge({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s6,
        vertical: AppSpace.s2,
      ),
      decoration: BoxDecoration(
        color: AppColors.wrongTint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        days == 0 ? 'D-DAY' : 'D-$days',
        style: AppText.of(
          AppFontSize.caption2,
          weight: W.heavy,
          color: AppColors.wrongText,
        ),
      ),
    );
  }
}
