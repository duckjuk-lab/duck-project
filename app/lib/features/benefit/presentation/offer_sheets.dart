import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../application/offerwall.dart';

/// 미션 상세 시트: 받을 포인트, 참여 방법, 주의사항, 참여 버튼
Future<void> showOfferDetail(BuildContext context, Offer offer) {
  return showAppSheet<void>(
    context,
    builder: (_) => Flexible(child: _OfferDetail(offer: offer)),
  );
}

class _OfferDetail extends ConsumerWidget {
  const _OfferDetail({required this.offer});

  final Offer offer;

  Future<void> _join(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(offerwallProvider.notifier);
    if (!ref.read(offerwallProvider).consented) {
      final agreed = await showOfferConsent(context);
      if (!agreed) return;
      controller.consent();
    }
    controller.start(offer, ref.read(clockProvider)());
    if (!context.mounted) return;
    Navigator.of(context).pop();
    // 오퍼월사 API 연동 뒤: start_offer 가 준 참여 URL 을 외부 브라우저·스토어로 연다
    showToast(context, '미션을 마치면 포인트가 들어와요. 내 참여에서 볼 수 있어요');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final joined = ref.watch(
      offerwallProvider.select((s) => s.participationOf(offer.id)),
    );
    final saved = ref.watch(
      offerwallProvider.select((s) => s.isSaved(offer.id)),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    EmojiTile(
                      emoji: offer.emoji,
                      color: offer.tile,
                      size: _detailTileSize,
                      emojiSize: 44,
                      radius: AppRadius.tile,
                    ),
                    const SizedBox(width: AppSpace.s16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '광고 · ${offer.kind.label}',
                            style: AppText.of(
                              AppFontSize.label,
                              color: AppColors.sub,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s2),
                          Text(
                            keepAll(offer.title),
                            semanticsLabel: offer.title,
                            style: AppText.of(
                              AppFontSize.title3,
                              weight: W.heavy,
                              leading: AppLeading.tight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s20),
                Container(
                  padding: const EdgeInsets.all(AppSpace.s16),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(AppRadius.cardSm),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '받는 포인트',
                        style: AppText.of(
                          AppFontSize.label,
                          color: AppColors.sub,
                        ),
                      ),
                      Text(
                        '+${formatPoint(offer.points)}',
                        style: AppText.of(
                          AppFontSize.display2,
                          weight: W.heavy,
                          color: AppColors.primaryStrong,
                          leading: AppLeading.display,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s8),
                      _InfoLine(
                        label: '걸리는 시간',
                        value: '약 ${offer.minutesLabel}',
                      ),
                      const SizedBox(height: AppSpace.s2),
                      _InfoLine(label: '포인트 지급', value: offer.payout),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.s24),
                Text(
                  '이렇게 하면 돼요',
                  style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
                ),
                const SizedBox(height: AppSpace.s12),
                for (final (i, step) in offer.steps.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: _stepSize,
                          height: _stepSize,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: AppColors.ink,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: AppText.of(
                              AppFontSize.caption2,
                              weight: W.heavy,
                              color: AppColors.onFill,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.s10),
                        Expanded(
                          child: Text(
                            keepAll(step),
                            semanticsLabel: step,
                            style: AppText.of(
                              AppFontSize.body,
                              leading: AppLeading.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (offer.cautions.isNotEmpty) ...[
                  const SizedBox(height: AppSpace.s10),
                  Container(
                    padding: const EdgeInsets.all(AppSpace.s14),
                    decoration: BoxDecoration(
                      color: AppColors.bg,
                      borderRadius: BorderRadius.circular(AppRadius.tileSm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '꼭 확인해 주세요',
                          style: AppText.of(AppFontSize.label, weight: W.bold),
                        ),
                        const SizedBox(height: AppSpace.s6),
                        for (final c in offer.cautions)
                          Text(
                            keepAll('· $c'),
                            semanticsLabel: c,
                            style: AppText.of(
                              AppFontSize.caption,
                              color: AppColors.sub,
                              leading: AppLeading.normal,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.s20),
              ],
            ),
          ),
        ),
        PrimaryCta(
          label: joined == null
              ? '참여하고 ${formatPoint(offer.points)} 받기'
              : '이미 참여했어요 · ${joined.status.label}',
          onPressed: joined == null ? () => _join(context, ref) : null,
        ),
        if (joined == null) ...[
          const SizedBox(height: AppSpace.s6),
          SubtleButton(
            label: saved ? '찜 빼기' : '나중에 하기 (찜)',
            onPressed: () {
              final now = ref
                  .read(offerwallProvider.notifier)
                  .toggleSave(offer.id);
              showToast(context, now ? '찜했어요. 충전소 찜 목록에서 볼 수 있어요' : '찜을 뺐어요');
            },
          ),
        ],
      ],
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _infoLabelWidth,
          child: Text(
            label,
            style: AppText.of(AppFontSize.label, color: AppColors.sub),
          ),
        ),
        Expanded(
          child: Text(
            keepAll(value),
            semanticsLabel: value,
            style: AppText.of(AppFontSize.label, weight: W.semibold),
          ),
        ),
      ],
    );
  }
}

/// 첫 참여 때 1회: 충전소 안내 + 광고 ID 제3자 제공 동의. 동의하면 true.
Future<bool> showOfferConsent(BuildContext context) async {
  final result = await showAppSheet<bool>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: MascotBubble(
            message: '광고주 미션을 하면 포인트를 드려요',
            bubbleColor: AppColors.bg,
          ),
        ),
        const SizedBox(height: AppSpace.s20),
        Text(
          '포인트 충전소 이용 안내',
          style: AppText.of(AppFontSize.title3, weight: W.heavy),
        ),
        const SizedBox(height: AppSpace.s8),
        for (final line in _consentLines)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: Text(
              keepAll('· $line'),
              semanticsLabel: line,
              style: AppText.of(
                AppFontSize.body,
                color: AppColors.sub,
                leading: AppLeading.normal,
              ),
            ),
          ),
        const SizedBox(height: AppSpace.s20),
        PrimaryCta(
          label: '동의하고 참여하기',
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: AppSpace.s6),
        SubtleButton(
          label: '다음에 할게요',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    ),
  );
  return result ?? false;
}

const _consentLines = [
  '미션 확인을 위해 회원 번호와 광고 ID를 광고 제휴사에 보내요',
  '포인트는 광고주가 확인한 뒤에 들어와요',
  '조건을 지키지 않으면 포인트가 지급되지 않아요',
];

/// 포인트가 안 들어왔을 때 문의. 보내면 true.
Future<bool> showOfferInquiry(
  BuildContext context,
  OfferParticipation participation,
) {
  // 오퍼월사 연동 뒤: 문의 폼(참여 시각·스크린샷) → 오퍼월사 CS API 로 접수
  return showConfirmSheet(
    context,
    title: '포인트가 안 들어왔나요?',
    message:
        '"${participation.offer.title}" 참여 기록을 광고 제휴사에 보내 확인을 요청해요. '
        '결과는 보통 3~5일 안에 알림으로 알려 드려요.',
    confirmLabel: '확인 요청하기',
  );
}

/// 상세 시트 그림 타일
const _detailTileSize = 72.0;

/// 참여 단계 번호 원
const _stepSize = 22.0;

/// 정보 줄 이름 칸
const _infoLabelWidth = 84.0;
