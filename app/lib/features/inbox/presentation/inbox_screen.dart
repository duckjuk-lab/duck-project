import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';

/// 알림함. 푸시 연동 전이라 비어 있는 상태만 있다.
class InboxScreen extends StatelessWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      title: '알림',
      onLeading: () => context.closeFlow(),
      header: FlowHeader(
        title: '알림',
        onLeading: () => context.closeFlow(),
        trailing: HeaderIconButton(
          icon: AppIconData.settings,
          label: '알림 설정',
          onTap: () => context.push(AppRoutes.notificationSettings),
        ),
      ),
      body: const Padding(
        padding: EdgeInsets.only(top: AppSpace.s60),
        child: EmptyState(
          emoji: EmojiAsset.babyChick,
          title: '새 알림이 없어요',
          message: '펫이 배고프거나 광고를 다시 볼 수 있으면\n여기서 알려드릴게요',
        ),
      ),
    );
  }
}
