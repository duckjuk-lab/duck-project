import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../rewards/application/reward_rules.dart';
import '../application/pet.dart';
import '../../review/presentation/ask_review.dart';
import '../../review/application/review_prompt.dart';

/// 성장 단계가 오른 순간 (기획서 P0-6). 먹이 2,000개라는 긴 목표 중간에 "해냈다" 순간을 만든다.
/// 마지막 단계(다 자람)는 [PetGrownScreen] 이 맡는다.
class PetStageUpScreen extends ConsumerStatefulWidget {
  const PetStageUpScreen({super.key});

  @override
  ConsumerState<PetStageUpScreen> createState() => _PetStageUpScreenState();
}

class _PetStageUpScreenState extends ConsumerState<PetStageUpScreen> {
  final _cardKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share(PetState pet, int? days) async {
    setState(() => _sharing = true);
    final text =
        '${josa(pet.name, '가', '이')} ${josa(pet.stageName, '가', '이')} 됐어요! '
        '${days == null ? '' : '함께한 지 $days일, '}덕분에에서 같이 펫 키워요.';
    try {
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: _sharePixelRatio);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          files: [
            XFile.fromData(
              bytes!.buffer.asUint8List(),
              mimeType: 'image/png',
              name: 'duckbun-pet.png',
            ),
          ],
        ),
      );
    } catch (e) {
      // 사진을 못 만들면 글만 공유한다
      debugPrint('[pet] 단계 업 사진 공유 실패: $e');
      await SharePlus.instance.share(ShareParams(text: text));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);
    final days = pet.daysTogether(ref.watch(clockProvider)());
    final next = pet.stage < petStages ? petStageNames[pet.stage] : null;
    final title =
        '${josa(pet.name, '가', '이')} ${josa(pet.stageName, '가', '이')} 됐어요!';
    final message = next == null
        ? '먹이 ${formatNumber(foodPerStage)}개를 다 먹었어요. '
              '${formatNumber(pet.foodToGrow)}개만 더 먹으면 다 자라요!'
        : '먹이 ${formatNumber(foodPerStage)}개를 다 먹었어요. 다음은 $next!';

    Future<void> close() async {
      // 2단계 이상 단계 업을 닫을 때 리뷰를 물을 수 있다 (기획서 3-13)
      if (pet.stage >= 2) {
        await askReviewIfDue(context, ref, ReviewMoment.stageUp);
      }
      if (context.mounted) context.closeFlow(AppRoutes.pet);
    }

    return HapticOnShow(
      child: FlowScaffold(
        leading: FlowLeading.close,
        onLeading: close,
        body: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s20,
            AppSpace.s24,
            AppSpace.s20,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 공유 사진에 그대로 들어가는 카드
              RepaintBoundary(
                key: _cardKey,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s20,
                    AppSpace.s28,
                    AppSpace.s20,
                    AppSpace.s20,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(AppRadius.cardLg),
                  ),
                  child: Column(
                    children: [
                      PopIn(
                        child: Container(
                          width: _artSize,
                          height: _artSize,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Emoji(
                            pet.species.face,
                            size: _petEmojiSize,
                            semanticLabel: pet.name,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s20),
                      Text(
                        days == null
                            ? '${pet.stage}단계'
                            : '${pet.stage}단계 · 함께한 지 $days일',
                        style: AppText.of(
                          AppFontSize.label,
                          weight: W.heavy,
                          color: AppColors.primaryStrong,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s4),
                      Semantics(
                        header: true,
                        child: Text(
                          keepAll(title),
                          semanticsLabel: title,
                          textAlign: TextAlign.center,
                          style: AppText.of(
                            AppFontSize.headline2,
                            weight: W.heavy,
                            leading: AppLeading.tight,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpace.s16),
                      Text(
                        '덕분에 · 1P = 1원, 펫 키우면 기프티콘',
                        textAlign: TextAlign.center,
                        style: AppText.of(
                          AppFontSize.caption,
                          weight: W.semibold,
                          color: AppColors.sub,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s20),
              Text(
                keepAll(message),
                semanticsLabel: message,
                textAlign: TextAlign.center,
                style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
              ),
              const SizedBox(height: AppSpace.s6),
              Text(
                '다 자라면 ${formatNumber(petGiftWon)}원 기프티콘',
                textAlign: TextAlign.center,
                style: AppText.of(
                  AppFontSize.body,
                  weight: W.bold,
                  color: AppColors.primaryStrong,
                ),
              ),
            ],
          ),
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrimaryCta(
              label: '사진 공유하기',
              onPressed: _sharing ? null : () => _share(pet, days),
            ),
            const SizedBox(height: AppSpace.s10),
            SubtleButton(label: '계속하기', onPressed: close),
          ],
        ),
      ),
    );
  }
}

/// 펫 그림
const _artSize = 136.0;
const _petEmojiSize = 96.0;

/// 공유 사진 해상도 (화면 크기의 배수)
const _sharePixelRatio = 3.0;
