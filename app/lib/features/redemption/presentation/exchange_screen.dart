import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../benefit/application/offerwall.dart';
import '../../benefit/presentation/offer_row.dart';
import '../../rewards/application/wallet.dart';
import '../application/catalog.dart';
import '../application/goal.dart';
import '../../rewards/application/rewarded_ad.dart';
import '../../rewards/presentation/watch_ad.dart';

/// 포인트로 상품 교환 (시안 FlowExchange)
class ExchangeScreen extends ConsumerWidget {
  const ExchangeScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = productById(productId);
    ref.watch(walletProvider.select((w) => w.points));
    // 교환에는 서버 잔액만 쓴다 (광고·퀴즈 포인트는 광고 확인 뒤)
    final points = ref.read(walletProvider.notifier).exchangeablePoints;
    final verified = ref.watch(couponProvider.select((c) => c.verified));
    final after = points - product.price;
    final enough = after >= 0;
    final gate = ref.watch(exchangeGateProvider);
    final needAds = enough && gate.gate == ExchangeGate.needAds;
    final closedToday = gate.gate == ExchangeGate.closedToday;
    final isGoal = ref.watch(goalProvider) == product.id;

    Future<void> exchange() async {
      final ok = await showConfirmSheet(
        context,
        leading: EmojiTile(
          emoji: product.emoji,
          color: product.tile,
          size: AppSize.listThumb,
          emojiSize: 46,
          radius: AppRadius.tile,
        ),
        title:
            '${formatPoint(product.price)}로\n${josa(product.name, '를', '을')} 받을까요?',
        message: closedToday
            ? '포인트는 바로 빠지고, 신청은 내일 순서대로 처리해요.'
            : '포인트는 바로 빠지고, $deliveryBusinessDays영업일 안에 기프티콘함으로 보내 드려요.',
        confirmLabel: '교환하기',
      );
      if (!ok || !context.mounted) return;
      // 본인인증은 인증 연동 때 붙인다. 지금은 바로 교환 신청.
      final result = await ref
          .read(couponProvider.notifier)
          .request(product, nextDay: closedToday);
      if (!context.mounted) return;
      final delivery = result.delivery;
      if (delivery == null) {
        showToast(
          context,
          result.error == ExchangeError.failed
              ? '교환 신청을 못 했어요. 잠시 뒤 다시 해 주세요'
              : '교환할 수 있는 포인트가 모자라요',
        );
        return;
      }
      ref.read(goalProvider.notifier).exchanged(product.id);
      rewardHaptic();
      final by = delivery.deliverBy;
      showToast(context, '${by.month}월 ${by.day}일까지 기프티콘함으로 보내 드려요');
      context.pushReplacement(AppRoutes.coupons);
    }

    return FlowScaffold(
      title: '교환하기',
      onLeading: () => context.closeFlow(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s8,
          AppSpace.s20,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                EmojiTile(
                  emoji: product.emoji,
                  color: product.tile,
                  size: _productArtSize,
                  emojiSize: 56,
                  radius: AppRadius.cardSm,
                ),
                const SizedBox(width: AppSpace.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.category,
                        style: AppText.of(
                          AppFontSize.label,
                          color: AppColors.sub,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        product.name,
                        style: AppText.of(AppFontSize.title4, weight: W.heavy),
                      ),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        formatPoint(product.price),
                        style: AppText.of(AppFontSize.title3, weight: W.heavy),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s24),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s18,
                vertical: AppSpace.s4,
              ),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(AppRadius.cardSm),
              ),
              child: Column(
                children: [
                  _BalanceRow(label: '지금 내 포인트', value: formatPoint(points)),
                  _BalanceRow(
                    label: '쓸 포인트',
                    value: '−${formatPoint(product.price)}',
                    valueColor: AppColors.primaryStrong,
                  ),
                  _BalanceRow(
                    label: '교환하고 남는 포인트',
                    value: enough ? formatPoint(after) : '부족해요',
                    valueColor: enough ? AppColors.ink : AppColors.danger,
                    divider: false,
                  ),
                ],
              ),
            ),
            if (!enough) ...[
              const SizedBox(height: AppSpace.s12),
              _Shortage(shortage: -after),
            ],
            if (needAds) ...[
              const SizedBox(height: AppSpace.s12),
              _NeedAds(count: gate.adsNeeded),
            ],
            if (closedToday) ...[
              const SizedBox(height: AppSpace.s12),
              const _Notice(
                title: '오늘 교환 신청이 많아요',
                body: '신청은 지금 받고, 내일 순서대로 처리해요.',
              ),
            ],
            const SizedBox(height: AppSpace.s12),
            Text(
              keepAll('1P는 1원이에요. 최소 교환 단위 없이 상품 가격만큼 모이면 바로 바꿀 수 있어요.'),
              semanticsLabel: '1P는 1원이에요. 최소 교환 단위 없이 상품 가격만큼 모이면 바로 바꿀 수 있어요.',
              style: AppText.of(AppFontSize.label, color: AppColors.sub),
            ),
            if (!verified) ...[
              const SizedBox(height: AppSpace.s20),
              Container(
                padding: const EdgeInsets.all(AppSpace.s18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.cardSm),
                  border: Border.all(color: AppColors.borderSoft),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AppIcon(
                          AppIconData.check,
                          size: AppIconSize.sm,
                          color: AppColors.primary,
                          strokeWidth: AppIconStroke.bold,
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Expanded(
                          child: Text(
                            '처음 교환이라 본인인증이 필요해요',
                            style: AppText.of(
                              AppFontSize.bodyLarge,
                              weight: W.heavy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.s8),
                    Text(
                      keepAll(
                        '휴대폰 본인인증은 첫 교환 때 한 번만 해요. 한 사람은 한 기기에서 한 계정만 쓸 수 있어요.',
                      ),
                      semanticsLabel: '휴대폰 본인인증은 첫 교환 때 한 번만 해요. 한 사람은 한 기기에서 한 계정만 쓸 수 있어요.',
                      style: AppText.of(
                        AppFontSize.label,
                        color: AppColors.sub,
                        leading: AppLeading.normal,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s12),
                    // 무엇을 하고 얼마나 걸리는지 (기획서 3-8 본인인증 안내)
                    for (final (i, step) in _verifySteps.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s4),
                        child: Text(
                          '${i + 1}. $step',
                          style: AppText.of(
                            AppFontSize.label,
                            weight: W.semibold,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpace.s8),
                    Text(
                      '1분쯤 걸려요. 인증 정보는 본인 확인과 중복 가입 확인에만 써요.',
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.bold,
                        color: AppColors.primaryStrong,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 지금 못 바꾸는 상품은 목표로 정해 두면 홈에서 진행을 보여 준다
          SubtleButton(
            label: isGoal ? '목표에서 빼기' : '목표로 정하기',
            onPressed: () {
              final goal = ref.read(goalProvider.notifier);
              if (isGoal) {
                goal.clear();
              } else {
                goal.set(product.id);
                showToast(context, '목표로 정했어요. 홈에서 얼마나 모였는지 보여 드려요');
              }
            },
          ),
          const SizedBox(height: AppSpace.s8),
          PrimaryCta(
            label: !enough
                ? '${formatPoint(-after)} 더 모아야 해요'
                : needAds
                ? '광고 ${gate.adsNeeded}번 더 보면 교환할 수 있어요'
                : verified
                ? '교환하기'
                : '본인인증하고 교환하기',
            onPressed: enough && !needAds ? exchange : null,
          ),
        ],
      ),
    );
  }
}

/// 포인트는 됐는데 광고가 모자랄 때 (기획서 3-8, #8). 탓하는 말투 없이 이유 한 줄.
class _NeedAds extends ConsumerWidget {
  const _NeedAds({required this.count});

  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s16),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TitleSub(
            title: '포인트는 다 모였어요! 광고 $count번만 더 보면 바꿀 수 있어요',
            sub: '광고를 봐 주신 만큼 기프티콘을 드릴 수 있어요. 모두에게 공정하게 나누기 위한 규칙이에요',
            titleStyle: AppText.of(AppFontSize.bodyLarge, weight: W.heavy),
          ),
          const SizedBox(height: AppSpace.s12),
          Row(
            children: [
              Expanded(
                child: SmallPrimaryButton(
                  label: adShortLabel,
                  onTap: () => watchAd(context, ref),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Expanded(
                child: SubtleButton(
                  label: '충전소 가기',
                  onPressed: () => context.push(AppRoutes.pointStation),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 교환 화면 안내 상자
class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: TitleSub(
        title: title,
        sub: body,
        titleStyle: AppText.of(AppFontSize.bodyLarge, weight: W.heavy),
      ),
    );
  }
}

/// 포인트가 모자랄 때: 충전소 미션 하나로 채울 수 있으면 그 미션을 바로 보여 준다
class _Shortage extends ConsumerWidget {
  const _Shortage({required this.shortage});

  final int shortage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offer = offerToCover(
      ref.watch(ageOffersProvider),
      ref.watch(offerwallProvider),
      shortage,
    );

    Widget link(String label, VoidCallback onTap) => Pressable(
      onTap: onTap,
      height: AppSize.buttonSm,
      radius: AppRadius.buttonSm,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
      child: Center(
        widthFactor: 1,
        child: Text(
          label,
          style: AppText.of(
            AppFontSize.label,
            weight: W.heavy,
            color: AppColors.primaryStrong,
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s16,
        AppSpace.s16,
        AppSpace.s16,
        AppSpace.s4,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TitleSub(
            title: '${formatPoint(shortage)}가 모자라요',
            sub: offer != null
                ? '충전소 미션 하나면 바로 채울 수 있어요'
                : '충전소 미션으로 빠르게 모아 보세요',
            titleStyle: AppText.of(AppFontSize.bodyLarge, weight: W.heavy),
          ),
          if (offer != null) ...[
            const SizedBox(height: AppSpace.s12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.tileSm),
              ),
              child: OfferRow(offer: offer, showDivider: false),
            ),
          ],
          const SizedBox(height: AppSpace.s4),
          Wrap(
            spacing: AppSpace.s12,
            children: [
              link('충전소 더보기', () => context.push(AppRoutes.pointStation)),
              link('출석·광고로 모으기', () => context.go(AppRoutes.benefit)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.ink,
    this.divider = true,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: AppColors.borderSoft))
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
            ),
          ),
          Text(
            value,
            style: AppText.of(
              AppFontSize.bodyLarge,
              weight: W.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// 교환 확인 상품 그림
const _productArtSize = 88.0;

/// 첫 교환 본인인증 순서 (휴대폰 본인확인)
const _verifySteps = [
  '이름·생년월일·통신사·휴대폰 번호 입력',
  '문자로 온 인증번호 입력',
  '확인되면 바로 교환 신청',
];
