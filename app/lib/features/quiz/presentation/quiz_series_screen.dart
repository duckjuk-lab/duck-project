import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/quiz_series.dart';
import 'quiz_screen.dart';

/// 퀴즈 시리즈 한 문제 (하루 1문제, 기획서 3-9)
class QuizSeriesScreen extends ConsumerWidget {
  const QuizSeriesScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(quizSeriesProvider(id));
    final controller = ref.read(quizSeriesProvider(id).notifier);
    final series = controller.series;
    final now = ref.watch(clockProvider)();
    final total = series.questions.length;
    final canSolve = controller.canSolve(now);
    final answeredToday = progress.solvedOn(now) && progress.selected != null;

    void close() => context.closeFlow(AppRoutes.benefit);

    // 오늘 풀 문제, 또는 오늘 푼 문제
    final index = canSolve ? progress.solved : progress.solved - 1;
    final done = progress.solved >= total;

    Widget body;
    if (!canSolve && !answeredToday) {
      body = _Waiting(
        title: done ? '${series.title}를 다 풀었어요' : '오늘 문제는 풀었어요',
        message: done
            ? '$total문제 중 ${progress.results.where((r) => r).length}개 정답, '
                  '가장 긴 연속 정답 ${progress.bestStreak}개'
            : '내일 ${progress.solved + 1}번째 문제가 열려요',
      );
    } else {
      final q = series.questions[index];
      final selected = canSolve ? null : progress.selected;
      final correct = selected == q.answerIndex;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${index + 1}번째 문제 · 연속 정답 ${progress.streak}개',
            style: AppText.of(
              AppFontSize.label,
              weight: W.bold,
              color: AppColors.sub,
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            q.question,
            style: AppText.of(
              AppFontSize.headline2,
              weight: W.heavy,
              leading: AppLeading.tight,
            ),
          ),
          const SizedBox(height: AppSpace.s22),
          for (var i = 0; i < q.options.length; i++) ...[
            QuizOption(
              index: i,
              label: q.options[i],
              mark: selected == null
                  ? QuizMark.none
                  : i == selected
                  ? (correct ? QuizMark.right : QuizMark.wrong)
                  : i == q.answerIndex
                  ? QuizMark.right
                  : QuizMark.none,
              onTap: selected == null ? () => controller.answer(i) : null,
            ),
            if (i < q.options.length - 1) const SizedBox(height: AppSpace.s10),
          ],
          if (selected != null) ...[
            const SizedBox(height: AppSpace.s20),
            Text(
              correct ? '정답이에요!' : '아쉬워요, 정답은 ${q.answerIndex + 1}번',
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s6),
            Text(
              q.explanation,
              style: AppText.of(AppFontSize.body, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s12),
            Text(
              progress.solved >= total
                  ? '시리즈를 다 풀었어요'
                  : '내일 ${progress.solved + 1}번째 문제가 열려요',
              style: AppText.of(
                AppFontSize.label,
                weight: W.bold,
                color: AppColors.primaryStrong,
              ),
            ),
          ],
        ],
      );
    }

    return FlowScaffold(
      title: '${series.title} ${progress.solved}/$total',
      leading: FlowLeading.close,
      onLeading: close,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s12,
          AppSpace.s20,
          AppSpace.s24,
        ),
        child: body,
      ),
      bottom: canSolve
          ? null
          : PrimaryCta(
              label: '확인',
              fontSize: AppFontSize.title5,
              onPressed: close,
            ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.s40),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppText.of(AppFontSize.title3, weight: W.heavy),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppText.of(AppFontSize.body, color: AppColors.sub),
        ),
      ],
    );
  }
}
