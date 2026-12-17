import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../rewards/application/ads.dart';
import '../application/quiz.dart';
import '../../rewards/application/rewarded_ad.dart';
import '../../rewards/presentation/watch_ad.dart';

/// 퀴즈 (시안 FlowQuizRight / FlowQuizWrong)
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key, required this.kind});

  final QuizKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quizProvider(kind));
    final served = ref.watch(todayQuizProvider(kind));
    final controller = ref.read(quizProvider(kind).notifier);

    void close() => context.closeFlow(AppRoutes.benefit);

    // 서버 문제를 받는 중이거나 받지 못했을 때
    if (served.value == null) {
      return FlowScaffold(
        title: kind == QuizKind.daily ? '오늘의 퀴즈' : '브랜드 퀴즈',
        leading: FlowLeading.close,
        onLeading: close,
        body: Center(
          child: served.isLoading
              ? const CircularProgressIndicator()
              : TitleSub(
                  title: '문제를 불러오지 못했어요',
                  sub: '잠시 뒤 다시 열어 주세요',
                  titleStyle: AppText.of(AppFontSize.title5, weight: W.heavy),
                  subStyle: AppText.of(AppFontSize.label, color: AppColors.sub),
                  gap: 6,
                ),
        ),
      );
    }

    final quiz = controller.quiz;
    final answered = state.answered;
    // 서버 문제는 채점 전까지 정답을 모르니 맞혔는지로 본다
    final correct = state.rewarded;
    final showAnswer = state.showAnswer;

    Widget? bottom;
    if (answered && correct) {
      bottom = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryCta(
            label: adLabel('보너스 받기'),
            caption: '1~10P 더, 확률 공개',
            fontSize: AppFontSize.title5,
            onPressed: () async {
              final ads = ref.read(adProvider.notifier);
              if (!await playRewardedAd(context, ref)) return;
              ads.completeWatch();
              if (context.mounted) context.pushReplacement(AppRoutes.adBonus);
            },
          ),
          const SizedBox(height: AppSpace.s10),
          SubtleButton(label: '다음에 할게요', onPressed: close),
        ],
      );
    } else if (showAnswer) {
      bottom = PrimaryCta(
        label: '확인',
        fontSize: AppFontSize.title5,
        onPressed: close,
      );
    } else if (answered) {
      bottom = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryCta(
            label: adLabel('다시 풀기'),
            fontSize: AppFontSize.title5,
            onPressed: () async {
              if (await playRewardedAd(context, ref)) controller.retry();
            },
          ),
          const SizedBox(height: AppSpace.s10),
          SubtleButton(label: '정답 볼게요', onPressed: controller.reveal),
        ],
      );
    }

    return FlowScaffold(
      title: kind == QuizKind.daily ? '오늘의 퀴즈' : '브랜드 퀴즈',
      leading: FlowLeading.close,
      onLeading: close,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s12,
          AppSpace.s20,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              // 브랜드 퀴즈는 광고임을 밝힌다 (기획서 S12)
              kind == QuizKind.brand ? '${quiz.category} · 광고' : quiz.category,
              style: AppText.of(
                AppFontSize.label,
                weight: W.bold,
                color: AppColors.sub,
              ),
            ),
            const SizedBox(height: AppSpace.s6),
            Text(
              quiz.question,
              style: AppText.of(
                AppFontSize.headline2,
                weight: W.heavy,
                leading: AppLeading.tight,
              ),
            ),
            const SizedBox(height: AppSpace.s22),
            for (var i = 0; i < quiz.options.length; i++) ...[
              QuizOption(
                index: i,
                label: quiz.options[i],
                mark: !answered
                    ? QuizMark.none
                    : i == state.selected
                    ? (correct ? QuizMark.right : QuizMark.wrong)
                    // 틀린 뒤 정답을 확인하면 정답 보기도 표시한다
                    : showAnswer && i == quiz.answerIndex
                    ? QuizMark.right
                    : QuizMark.none,
                onTap: answered ? null : () => controller.answer(i),
              ),
              if (i < quiz.options.length - 1)
                const SizedBox(height: AppSpace.s10),
            ],
            if (answered) ...[
              const SizedBox(height: AppSpace.s20),
              Container(
                padding: const EdgeInsets.all(AppSpace.s18),
                decoration: BoxDecoration(
                  color: correct ? AppColors.primaryTint : AppColors.bg,
                  borderRadius: BorderRadius.circular(AppRadius.cardSm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TitleSub(
                      title: correct
                          ? '정답이에요, ${quiz.rewardPoints}P와 먹이 $quizFood개!'
                          : showAnswer
                          ? '정답은 ${quiz.answerIndex + 1}번 ${quiz.options[quiz.answerIndex]}'
                          : '아쉽게 틀렸어요',
                      sub: showAnswer
                          ? quiz.explanation
                          : '광고를 보면 이 문제를 한 번 더 풀 수 있어요. 맞히면 정답과 똑같이 받아요.',
                      titleStyle: AppText.of(
                        AppFontSize.title5,
                        weight: W.heavy,
                      ),
                      subStyle: AppText.of(
                        AppFontSize.label,
                        color: AppColors.sub,
                        leading: AppLeading.normal,
                      ),
                      gap: 6,
                    ),
                    if (showAnswer && quiz.source != null) ...[
                      const SizedBox(height: AppSpace.s6),
                      Text(
                        '출처: ${quiz.source}',
                        style: AppText.of(
                          AppFontSize.caption2,
                          color: AppColors.sub,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (showAnswer) ...[
                const SizedBox(height: AppSpace.s12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _HelpfulChip(
                    selected: state.helpful,
                    onTap: controller.toggleHelpful,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      bottom: bottom,
    );
  }
}

enum QuizMark { none, right, wrong }

/// "이 퀴즈 유익했어요" 한 번 누르기 (문제 품질 데이터)
class _HelpfulChip extends StatelessWidget {
  const _HelpfulChip({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: Pressable(
        onTap: onTap,
        height: _helpfulHeight,
        radius: AppRadius.pill,
        color: selected ? AppColors.primaryTint : AppColors.surface,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14),
        semanticLabel: '이 퀴즈 유익했어요',
        child: Center(
          widthFactor: 1,
          child: Text(
            selected ? '유익했다고 남겼어요' : '이 퀴즈 유익했어요',
            style: AppText.of(
              AppFontSize.label,
              weight: W.bold,
              color: selected ? AppColors.primaryStrong : AppColors.sub,
            ),
          ),
        ),
      ),
    );
  }
}

/// 유익했어요 버튼 높이 (누르는 영역은 48로 넓어진다)
const _helpfulHeight = 36.0;

class QuizOption extends StatelessWidget {
  const QuizOption({
    super.key,
    required this.index,
    required this.label,
    required this.mark,
    required this.onTap,
  });

  final int index;
  final String label;
  final QuizMark mark;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, border, textColor, weight) = switch (mark) {
      QuizMark.none => (
        AppColors.surface,
        Border.all(color: AppColors.border),
        AppColors.ink,
        W.regular,
      ),
      QuizMark.right => (
        AppColors.rightTint,
        Border.all(color: AppColors.success, width: AppStroke.selected),
        AppColors.rightText,
        W.heavy,
      ),
      QuizMark.wrong => (
        AppColors.wrongTint,
        Border.all(color: AppColors.wrong, width: AppStroke.selected),
        AppColors.wrongText,
        W.bold,
      ),
    };

    final badge = switch (mark) {
      QuizMark.none => Container(
        width: _markSize,
        height: _markSize,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.bg,
          shape: BoxShape.circle,
        ),
        child: Text(
          '${index + 1}',
          style: AppText.of(AppFontSize.caption, weight: W.heavy),
        ),
      ),
      QuizMark.right => _circleIcon(AppColors.success, AppIconData.check, 16),
      QuizMark.wrong => _circleIcon(AppColors.wrong, AppIconData.close, 14),
    };

    return Pressable(
      onTap: onTap,
      height: _optionHeight,
      radius: AppRadius.button,
      color: bg,
      border: border,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      semanticLabel: '${index + 1}번 $label',
      child: Row(
        children: [
          badge,
          const SizedBox(width: AppSpace.s12),
          Text(
            label,
            style: AppText.of(
              AppFontSize.subtitle,
              weight: weight,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  static Widget _circleIcon(Color color, AppIconData icon, double size) {
    return Container(
      width: _markSize,
      height: _markSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: AppIcon(
        icon,
        size: size,
        color: AppColors.onFill,
        strokeWidth: AppIconStroke.heavy,
      ),
    );
  }
}

/// 보기 앞 표시 원
const _markSize = 26.0;

/// 보기 높이
const _optionHeight = 58.0;
