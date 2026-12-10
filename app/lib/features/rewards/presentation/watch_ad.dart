import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/feedback.dart';
import '../application/ads.dart';

/// 광고 보기. 볼 수 있으면 바로 보고 보상 화면으로, 아니면 언제 볼 수 있는지 알려준다.
/// (홈 오늘 먹이, 홈 더기 말풍선, 혜택 탭이 함께 쓴다)
void watchAd(BuildContext context, WidgetRef ref) {
  final ad = ref.read(adProvider);
  if (ad.reachedLimit) {
    showToast(context, '오늘 볼 수 있는 광고를 다 봤어요');
    return;
  }
  final remaining = ad.remaining(ref.read(clockProvider)());
  if (remaining > Duration.zero) {
    final m = remaining.inMinutes;
    final s = remaining.inSeconds % 60;
    showToast(context, '${m > 0 ? '$m분 ' : ''}$s초 뒤에 다시 볼 수 있어요');
    return;
  }
  // 광고 SDK 연동 전: 시청 완료로 바로 처리
  ref.read(adProvider.notifier).completeWatch();
  context.push(AppRoutes.adBonus);
}
