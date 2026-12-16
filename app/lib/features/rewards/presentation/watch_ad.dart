import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/feedback.dart';
import '../application/ads.dart';
import '../application/rewarded_ad.dart';

/// 보상형 광고 한 편 보기 (모든 "광고 보고 ~" 버튼이 함께 쓴다).
/// 끝까지 봤으면 true. 못 불러왔거나 중간에 닫았으면 안내하고 false.
/// true 면 부른 쪽은 화면이 닫혔더라도 보상을 준다 (이미 본 광고는 보상을 준다).
Future<bool> playRewardedAd(BuildContext context, WidgetRef ref) async {
  final outcome = await ref.read(rewardedAdProvider)();
  if (outcome == AdOutcome.rewarded) return true;
  if (context.mounted) {
    showToast(
      context,
      outcome == AdOutcome.notLoaded
          ? adNotLoadedMessage
          : adClosedEarlyMessage,
    );
  }
  return false;
}

/// 광고 보기. 볼 수 있으면 광고를 보고 보상 화면으로, 아니면 언제 볼 수 있는지 알려준다.
/// (홈 오늘 먹이, 홈 더기 말풍선, 혜택 탭, 교환 화면이 함께 쓴다)
Future<void> watchAd(BuildContext context, WidgetRef ref) async {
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
  // 광고 수와 보상은 끝까지 본 경우에만
  final notifier = ref.read(adProvider.notifier);
  if (!await playRewardedAd(context, ref)) return;
  notifier.completeWatch();
  if (context.mounted) await context.push(AppRoutes.adBonus);
}
