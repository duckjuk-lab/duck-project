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
import 'gift_share.dart';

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
    final deliveries = ref.watch(couponProvider.select((c) => c.deliveries));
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
          // 교환했는데 아직 안 온 것: 맨 위 카드 (발송 준비 중 / 확인이 더 필요해요)
          if (_tab == _CouponTab.usable)
            for (final d in deliveries)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s20,
                  AppSpace.s8,
                  AppSpace.s20,
                  AppSpace.s8,
                ),
                child: _DeliveryCard(delivery: d),
              ),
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
                                    c.giftFrom == null
                                        ? c.product.brand
                                        : petGiftLabel(c.giftFrom!),
                                    style: AppText.of(
                                      AppFontSize.label,
                                      weight: c.giftFrom == null
                                          ? W.regular
                                          : W.bold,
                                      color: c.giftFrom == null
                                          ? AppColors.sub
                                          : AppColors.primary,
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

/// 교환 신청 카드. 발송되면 바코드 기프티콘으로 바뀌고 푸시가 온다.
class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.delivery});

  final Delivery delivery;

  @override
  Widget build(BuildContext context) {
    final d = delivery;
    final review = d.status == DeliveryStatus.needsReview;
    final asked = '${d.requestedAt.month}월 ${d.requestedAt.day}일 교환';
    return Container(
      padding: const EdgeInsets.all(AppSpace.s16),
      decoration: BoxDecoration(
        color: review ? AppColors.wrongTint : AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EmojiTile(
                emoji: d.product.emoji,
                color: d.product.tile,
                size: _deliveryTileSize,
                emojiSize: 30,
                radius: AppRadius.tileSm,
              ),
              const SizedBox(width: AppSpace.s12),
              Expanded(
                child: TitleSub(
                  title: review ? '확인이 더 필요해요' : '발송 준비 중',
                  sub: '${d.product.name} · $asked',
                  titleStyle: AppText.of(
                    AppFontSize.bodyLarge,
                    weight: W.heavy,
                    color: review
                        ? AppColors.wrongText
                        : AppColors.primaryStrong,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          Text(
            review
                ? '쓴 포인트는 돌려드렸어요. 고객센터에 문의해 주시면 빠르게 확인해 드릴게요.'
                : '${d.deliverBy.month}월 ${d.deliverBy.day}일까지 보내 드려요. 오면 알림으로 알려 드릴게요.',
            style: AppText.of(
              AppFontSize.label,
              color: AppColors.sub,
              leading: AppLeading.normal,
            ),
          ),
          if (review) ...[
            const SizedBox(height: AppSpace.s10),
            Align(
              alignment: Alignment.centerLeft,
              child: SmallPrimaryButton(
                label: '고객센터 문의',
                onTap: () => context.push(AppRoutes.support),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 교환 신청 카드 상품 그림
const _deliveryTileSize = 44.0;
