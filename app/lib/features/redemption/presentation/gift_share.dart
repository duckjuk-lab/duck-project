import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../application/catalog.dart';

/// "콩떡이 준 선물"
String petGiftLabel(String petName) => '${josa(petName, '가', '이')} 준 선물';

/// 펫 선물 기프티콘 맨 위 카드 (기획서 3-7 펫 선물 카드)
class PetGiftBanner extends StatelessWidget {
  const PetGiftBanner({super.key, required this.petName});

  final String petName;

  @override
  Widget build(BuildContext context) {
    final face = PetSpecies.values
        .where((s) => s.petName == petName)
        .map((s) => s.face)
        .firstOrNull;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpace.cardPad),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        children: [
          Emoji(face ?? EmojiAsset.wrappedGift, size: AppIconSize.xl),
          const SizedBox(width: AppSpace.s12),
          Expanded(
            child: TitleSub(
              title: petGiftLabel(petName),
              sub: '다 자란 ${josa(petName, '가', '이')} 고마운 마음을 담아 보냈어요',
              titleStyle: AppText.of(
                AppFontSize.subtitle,
                weight: W.heavy,
                color: AppColors.primary,
              ),
              gap: AppSpace.s2,
            ),
          ),
        ],
      ),
    );
  }
}

/// 첫 기프티콘 인증샷 (기획서 3-7): 바코드 없이 상품만 담은 카드를 그림으로 공유한다.
Future<void> showFirstGiftShare(BuildContext context, Coupon coupon) {
  return showAppSheet<void>(
    context,
    builder: (context) => _FirstGiftShare(coupon: coupon),
  );
}

class _FirstGiftShare extends StatefulWidget {
  const _FirstGiftShare({required this.coupon});

  final Coupon coupon;

  @override
  State<_FirstGiftShare> createState() => _FirstGiftShareState();
}

class _FirstGiftShareState extends State<_FirstGiftShare> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  static const _text = '덕분에로 받은 첫 기프티콘! 펫 키우고 포인트 모아서 받았어요.';

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: _sharePixelRatio);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      await SharePlus.instance.share(
        ShareParams(
          text: _text,
          files: [
            XFile.fromData(
              bytes!.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'duckbun-first-gift.png',
            ),
          ],
        ),
      );
    } catch (e) {
      // 사진을 못 만들면 글만 공유한다
      debugPrint('[gift] 인증샷 공유 실패: $e');
      await SharePlus.instance.share(ShareParams(text: _text));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.coupon.product;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        RepaintBoundary(
          key: _cardKey,
          child: Container(
            padding: const EdgeInsets.all(AppSpace.s24),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppRadius.cardLg),
            ),
            child: Column(
              children: [
                Text(
                  '덕분에로 받은 첫 기프티콘!',
                  textAlign: TextAlign.center,
                  style: AppText.of(AppFontSize.title3, weight: W.heavy),
                ),
                const SizedBox(height: AppSpace.s16),
                EmojiTile(
                  emoji: p.emoji,
                  color: p.tile,
                  size: _artSize,
                  emojiSize: 72,
                  radius: AppRadius.art,
                ),
                const SizedBox(height: AppSpace.s12),
                Text(
                  p.name,
                  style: AppText.of(AppFontSize.subtitle, weight: W.bold),
                ),
                if (widget.coupon.giftFrom != null) ...[
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    petGiftLabel(widget.coupon.giftFrom!),
                    style: AppText.of(
                      AppFontSize.body,
                      color: AppColors.primary,
                      weight: W.bold,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.s12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Emoji(EmojiAsset.babyChick, size: AppIconSize.md),
                    const SizedBox(width: AppSpace.s4),
                    Text(
                      '덕분에',
                      style: AppText.of(AppFontSize.label, weight: W.heavy),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s10),
        Text(
          '바코드는 담기지 않아요',
          textAlign: TextAlign.center,
          style: AppText.of(AppFontSize.caption, color: AppColors.sub),
        ),
        const SizedBox(height: AppSpace.s16),
        PrimaryCta(label: '공유하기', onPressed: _sharing ? null : _share),
      ],
    );
  }
}

const _artSize = 120.0;
const _sharePixelRatio = 3.0;
