import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/korean.dart';
import '../../../core/design/widgets.dart';
import '../application/catalog.dart';
import 'gift_share.dart';
import '../../review/presentation/ask_review.dart';
import '../../review/application/review_prompt.dart';

/// 교환한 기프티콘 바코드 (시안 FlowCoupon)
class CouponScreen extends ConsumerWidget {
  const CouponScreen({super.key, required this.couponId});

  final String couponId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coupons = ref.watch(couponProvider.select((c) => c.coupons));
    final coupon = coupons.where((c) => c.id == couponId).firstOrNull;
    void close() => context.closeFlow(AppRoutes.my);

    if (coupon == null) {
      return FlowScaffold(
        title: '기프티콘',
        onLeading: close,
        body: Padding(
          padding: const EdgeInsets.only(top: _emptyTop),
          child: Center(
            child: Text(
              '기프티콘을 찾을 수 없어요',
              style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
            ),
          ),
        ),
      );
    }

    final p = coupon.product;
    final until = coupon.validUntil;
    final isFirst = ref.watch(
      couponProvider.select((c) => c.firstCouponId == coupon.id),
    );

    return FlowScaffold(
      title: '기프티콘',
      onLeading: close,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s8,
          AppSpace.s20,
          0,
        ),
        child: Column(
          children: [
            if (coupon.giftFrom != null) ...[
              PetGiftBanner(petName: coupon.giftFrom!),
              const SizedBox(height: AppSpace.s16),
            ],
            Opacity(
              opacity: coupon.used ? 0.4 : 1,
              child: EmojiTile(
                emoji: p.emoji,
                color: p.tile,
                size: _productArtSize,
                emojiSize: 112,
                radius: AppRadius.art,
              ),
            ),
            const SizedBox(height: AppSpace.s18),
            Text(
              p.brand,
              style: AppText.of(AppFontSize.body, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              p.name,
              style: AppText.of(AppFontSize.title1, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s16,
                vertical: AppSpace.s20,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppColors.borderSoft),
              ),
              child: Column(
                children: [
                  Opacity(
                    opacity: coupon.used ? 0.25 : 1,
                    child: Semantics(
                      label: '바코드',
                      child: CustomPaint(
                        size: _barcodeSize,
                        painter: _BarcodePainter(coupon.barcode),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s10),
                  Text(
                    coupon.barcode,
                    style: AppText.of(
                      AppFontSize.subtitle,
                      weight: W.bold,
                      letterSpacingEm: 0,
                    ).copyWith(letterSpacing: 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s14),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s16,
                vertical: AppSpace.s14,
              ),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      coupon.used ? '상태' : '쓸 수 있는 기간',
                      style: AppText.of(AppFontSize.body, color: AppColors.sub),
                    ),
                  ),
                  Text(
                    coupon.used
                        ? '사용 완료'
                        : '${until.year}년 ${until.month}월 ${until.day}일까지',
                    style: AppText.of(AppFontSize.body, weight: W.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s14),
            Text(
              keepAll('매장에서 바코드를 보여주세요. 다 쓰면 기프티콘함에서 사용 완료로 바뀌어요.'),
              semanticsLabel: '매장에서 바코드를 보여주세요. 다 쓰면 기프티콘함에서 사용 완료로 바뀌어요.',
              textAlign: TextAlign.center,
              style: AppText.of(
                AppFontSize.label,
                color: AppColors.sub,
                leading: AppLeading.normal,
              ),
            ),
            if (isFirst) ...[
              const SizedBox(height: AppSpace.s14),
              TextLink(
                '첫 기프티콘 인증샷 공유하기',
                onTap: () => showFirstGiftShare(context, coupon),
              ),
            ],
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: coupon.used ? '사용 완료된 기프티콘이에요' : '사용 완료로 표시하기',
        onPressed: coupon.used
            ? null
            : () async {
                final ok = await showConfirmSheet(
                  context,
                  title: '사용 완료로 표시할까요?',
                  message: '매장에서 쓰고 난 뒤에 눌러 주세요. 기프티콘함의 사용 완료 목록으로 옮겨져요.',
                  confirmLabel: '사용 완료로 표시',
                );
                if (!ok || !context.mounted) return;
                ref.read(couponProvider.notifier).markUsed(coupon.id);
                await askReviewIfDue(context, ref, ReviewMoment.couponUsed);
                if (context.mounted) close();
              },
      ),
    );
  }
}

/// 바코드 모양 (실제 스캔용이 아닌 표시용). 발급 연동 시 공급사 바코드 이미지로 바꾼다.
class _BarcodePainter extends CustomPainter {
  _BarcodePainter(this.code);

  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    final digits = code.replaceAll(RegExp(r'\D'), '');
    final widths = <double>[];
    for (var i = 0; i < 48; i++) {
      final d = digits.isEmpty
          ? i
          : digits.codeUnitAt(i % digits.length) + i * 7;
      widths.add(1.0 + d % 4);
    }
    final total = widths.fold<double>(0, (a, b) => a + b);
    final scale = size.width / total;
    final paint = Paint()..color = AppColors.ink;
    var x = 0.0;
    for (var i = 0; i < widths.length; i++) {
      final w = widths[i] * scale;
      if (i.isEven) canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.code != code;
}

/// 쿠폰이 없을 때 안내 문구 위 여백
const _emptyTop = 120.0;

/// 쿠폰 상품 그림
const _productArtSize = 180.0;

/// 바코드
const _barcodeSize = Size(220, 72);
