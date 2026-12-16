import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/inbox.dart';

/// 알림함: 종류 탭 (전체 · 펫 · 보상 · 교환 · 공지)
class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  var _kind = InboxKind.all;

  @override
  Widget build(BuildContext context) {
    // 목록을 먼저 만들고 지금 시간을 읽어야 "2시간 전"이 "1시간 전"으로 잘리지 않는다
    final items = ref
        .watch(keptInboxProvider)
        .where((i) => _kind == InboxKind.all || i.kind == _kind)
        .toList();
    final now = ref.watch(clockProvider)();

    String ago(DateTime at) {
      final d = now.difference(at);
      if (d.inMinutes < 60) return '${d.inMinutes}분 전';
      if (d.inHours < 24) return '${d.inHours}시간 전';
      return '${d.inDays}일 전';
    }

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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.s8),
          ChoiceChipRow<InboxKind>(
            values: InboxKind.values,
            selected: _kind,
            label: (k) => k.label,
            onSelected: (k) => setState(() => _kind = k),
          ),
          const SizedBox(height: AppSpace.s8),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpace.s40),
              child: EmptyState(
                emoji: EmojiAsset.babyChick,
                title: '새 알림이 없어요',
                message: '펫이 배고프거나 기프티콘이 오면\n여기서 알려드릴게요',
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: Column(
                children: [
                  for (final item in items)
                    DividedRow(
                      onTap: item.route == null
                          ? null
                          : () => context.push(item.route!),
                      showDivider: item != items.last,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.kind.label} · ${ago(item.at)}',
                                  style: AppText.of(
                                    AppFontSize.caption,
                                    weight: W.bold,
                                    color: AppColors.sub,
                                  ),
                                ),
                                const SizedBox(height: AppSpace.s4),
                                TitleSub(
                                  title: item.title,
                                  sub: item.body,
                                  titleStyle: AppText.of(
                                    AppFontSize.subtitle,
                                    weight: W.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s20,
              AppSpace.s24,
              AppSpace.s20,
              AppSpace.s32,
            ),
            child: Text(
              '알림은 $inboxKeepDays일 동안 보관해요',
              textAlign: TextAlign.center,
              style: AppText.of(AppFontSize.caption, color: AppColors.sub),
            ),
          ),
        ],
      ),
    );
  }
}
