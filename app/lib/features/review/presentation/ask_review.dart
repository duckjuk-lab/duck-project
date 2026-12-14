import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/config/env.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/review_prompt.dart';

/// 스토어 리뷰 창을 띄우는 함수. 앱에서는 스토어 리뷰 패키지(in_app_review)를 붙일 때 바꾼다.
/// 둘러보기 웹에서는 "여기서 스토어 리뷰 창이 떠요" 자리 시트를 보여 준다.
final storeReviewProvider = Provider<Future<void> Function(BuildContext)>(
  (ref) => (context) async {
    if (!Env.demo) return;
    await showAppSheet<void>(context, builder: (_) => const _ReviewStandIn());
  },
);

/// 좋은 순간이 끝날 때 부른다. 규칙(기획서 3-13)에 맞으면 스토어 리뷰 창을 띄운다.
/// "별점 주실래요?" 를 먼저 묻지 않고 바로 스토어 창 (스토어 정책).
Future<void> askReviewIfDue(
  BuildContext context,
  WidgetRef ref,
  ReviewMoment moment,
) async {
  final now = ref.read(clockProvider)();
  final prompt = ref.read(reviewPromptProvider.notifier);
  if (!prompt.canAsk(now)) return;
  prompt.asked(now);
  await ref.read(storeReviewProvider)(context);
}

/// 시안용 자리 표시. 실제 앱에서는 스토어가 그린 별점 창이 뜬다.
class _ReviewStandIn extends StatelessWidget {
  const _ReviewStandIn();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '스토어 리뷰 창 자리',
          style: AppText.of(AppFontSize.title3, weight: W.heavy),
        ),
        const SizedBox(height: AppSpace.s8),
        Text(
          '실제 앱에서는 여기서 구글 플레이·앱스토어의 별점 창이 바로 떠요. '
          '덕분에가 먼저 "별점 주실래요?" 를 묻지 않아요.',
          style: AppText.of(AppFontSize.body, color: AppColors.sub),
        ),
        const SizedBox(height: AppSpace.s20),
        PrimaryCta(label: '확인', onPressed: () => Navigator.of(context).pop()),
      ],
    );
  }
}
