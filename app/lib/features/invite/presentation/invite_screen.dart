import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../application/invite.dart';

/// 친구 초대. 친구가 3일 출석하면 나는 300P, 친구는 먹이 300개.
class InviteScreen extends ConsumerWidget {
  const InviteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invite = ref.watch(inviteProvider);

    return FlowScaffold(
      title: '친구 초대',
      onLeading: () => context.closeFlow(AppRoutes.benefit),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s16,
          AppSpace.s20,
          AppSpace.s24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: EmojiCircle(
                emoji: EmojiAsset.wrappedGift,
                color: AppColors.primarySoft,
                size: _artSize,
                emojiSize: 56,
              ),
            ),
            const SizedBox(height: AppSpace.s20),
            Text(
              '친구가 $inviteAttendDays일 출석하면\n나는 ${formatPoint(inviterPoints)}, 친구는 먹이 $inviteeFood개',
              textAlign: TextAlign.center,
              style: AppText.of(
                AppFontSize.title3,
                weight: W.heavy,
                leading: AppLeading.tight,
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              keepAll('친구가 내 초대 코드로 가입한 뒤 $inviteAttendDays일 출석하면 함께 받아요'),
              textAlign: TextAlign.center,
              style: AppText.of(AppFontSize.body, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s24),
            Pressable(
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: invite.code));
                if (context.mounted) showToast(context, '초대 코드를 복사했어요');
              },
              color: AppColors.bg,
              radius: AppRadius.card,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s20,
                vertical: AppSpace.s16,
              ),
              semanticLabel: '내 초대 코드 ${invite.code}, 눌러서 복사',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '내 초대 코드',
                    style: AppText.of(AppFontSize.label, color: AppColors.sub),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          invite.code,
                          style: AppText.of(
                            AppFontSize.title4,
                            weight: W.heavy,
                          ),
                        ),
                      ),
                      Text(
                        '복사',
                        style: AppText.of(
                          AppFontSize.label,
                          weight: W.bold,
                          color: AppColors.primaryStrong,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s32),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '초대한 친구 ${invite.friends.length}명',
                    style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
                  ),
                ),
                Text(
                  '받은 포인트 ${formatPoint(invite.earnedPoints)}',
                  style: AppText.of(AppFontSize.label, color: AppColors.sub),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s4),
            for (final f in invite.friends)
              DividedRow(
                showDivider: f != invite.friends.last,
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(f.name, style: AppText.of(AppFontSize.body)),
                    ),
                    Text(
                      f.rewarded
                          ? '+${formatPoint(inviterPoints)}'
                          : '출석 ${f.attendedDays}/$inviteAttendDays일',
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.bold,
                        color: f.rewarded
                            ? AppColors.primaryStrong
                            : AppColors.sub,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: '초대 링크 보내기',
        onPressed: () =>
            SharePlus.instance.share(ShareParams(text: invite.shareText)),
      ),
    );
  }
}

/// 선물 그림
const _artSize = 96.0;
