import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/session/session.dart';
import '../../onboarding/application/onboarding.dart';
import '../application/notification_prefs.dart';

const appVersion = '0.1.0';

/// 설정
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(notificationPrefsProvider);

    Future<void> logout() async {
      final ok = await showConfirmSheet(
        context,
        title: '로그아웃할까요?',
        message: '다시 로그인하면 포인트와 펫은 그대로 있어요.',
        confirmLabel: '로그아웃',
      );
      if (!ok || !context.mounted) return;
      // 화면은 바로 로그인으로 보내고, 서버 로그아웃은 뒤에서 마친다
      unawaited(ref.read(sessionProvider.notifier).logOut());
      context.go(AppRoutes.login);
    }

    return FlowScaffold(
      title: '설정',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _GroupTitle('알림'),
            SettingsRow(
              title: '알림 설정',
              trailing: notificationSummary(prefs.length),
              onTap: () => context.push(AppRoutes.notificationSettings),
            ),
            const _GroupTitle('서비스'),
            SettingsRow(
              title: '공지사항',
              onTap: () => context.push(AppRoutes.notices),
            ),
            SettingsRow(
              title: '약관 및 정책',
              onTap: () => context.push(AppRoutes.termsList),
            ),
            SettingsRow(
              title: '오픈소스 라이선스',
              onTap: () => showLicensePage(
                context: context,
                applicationName: '덕분에',
                applicationVersion: appVersion,
              ),
            ),
            SettingsRow(
              title: '앱 버전',
              trailing: appVersion,
              showChevron: false,
            ),
            const _GroupTitle('계정'),
            SettingsRow(title: '로그아웃', onTap: logout),
            const SizedBox(height: AppSpace.s24),
            Center(
              child: TextLink(
                '탈퇴하기',
                onTap: () => context.push(AppRoutes.withdraw),
              ),
            ),
            const SizedBox(height: AppSpace.s40),
          ],
        ),
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s24, bottom: AppSpace.s4),
      child: Text(
        text,
        style: AppText.of(
          AppFontSize.label,
          weight: W.bold,
          color: AppColors.sub,
        ),
      ),
    );
  }
}

/// 설정 목록 한 줄
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.trailing,
    this.onTap,
    this.showChevron = true,
  });

  final String title;
  final String? trailing;
  final VoidCallback? onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppText.of(AppFontSize.subtitle))),
          if (trailing != null)
            Text(
              trailing!,
              style: AppText.of(AppFontSize.label, color: AppColors.sub),
            ),
          if (showChevron && onTap != null) ...[
            const SizedBox(width: AppSpace.s4),
            const AppIcon(
              AppIconData.chevronRight,
              size: AppIconSize.sm,
              color: AppColors.chevron,
            ),
          ],
        ],
      ),
    );
  }
}

/// 알림 설정
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(notificationPrefsProvider);
    final controller = ref.read(notificationPrefsProvider.notifier);

    // 끌 수 없는 알림: 스위치 대신 "항상 켜짐"
    Widget lockedRow(PushKind kind) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Row(
          children: [
            Expanded(
              child: TitleSub(
                title: kind.title,
                sub: kind.description,
                titleStyle: AppText.of(
                  AppFontSize.subtitle,
                  weight: W.semibold,
                ),
                subStyle: AppText.of(
                  AppFontSize.label,
                  color: AppColors.sub,
                  leading: AppLeading.normal,
                ),
                gap: 4,
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Text(
              '항상 켜짐',
              style: AppText.of(
                AppFontSize.label,
                weight: W.semibold,
                color: AppColors.sub,
              ),
            ),
          ],
        ),
      ),
    );

    Widget groupTitle(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s16),
      child: Text(
        text,
        style: AppText.of(
          AppFontSize.label,
          weight: W.bold,
          color: AppColors.sub,
        ),
      ),
    );

    Widget row(PushKind kind) => MergeSemantics(
      child: Pressable(
        onTap: () => controller.toggle(kind),
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Row(
          children: [
            Expanded(
              child: TitleSub(
                title: kind.title,
                sub: kind.description,
                titleStyle: AppText.of(
                  AppFontSize.subtitle,
                  weight: W.semibold,
                ),
                subStyle: AppText.of(
                  AppFontSize.label,
                  color: AppColors.sub,
                  leading: AppLeading.normal,
                ),
                gap: 4,
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Switch(
              value: prefs.contains(kind),
              onChanged: (_) => controller.toggle(kind),
              activeTrackColor: AppColors.primary,
              activeThumbColor: AppColors.surface,
              inactiveTrackColor: AppColors.line,
              inactiveThumbColor: AppColors.surface,
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );

    return FlowScaffold(
      title: '알림 설정',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s8,
          AppSpace.s20,
          AppSpace.s40,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpace.s16),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(AppRadius.tile),
              ),
              child: Row(
                children: [
                  const AppIcon(
                    AppIconData.bell,
                    size: AppIconSize.md,
                    strokeWidth: AppIconStroke.light,
                  ),
                  const SizedBox(width: AppSpace.s10),
                  Expanded(
                    child: Text(
                      '알림은 하루 최대 $dailyPushLimit번까지만 보내요',
                      style: AppText.of(AppFontSize.body, weight: W.semibold),
                    ),
                  ),
                ],
              ),
            ),
            groupTitle('꼭 필요한 알림'),
            for (final kind in PushKind.values.where((k) => k.locked))
              lockedRow(kind),
            groupTitle('할 일 알림'),
            for (final kind in PushKind.values.where(
              (k) => !k.meal && !k.locked,
            ))
              row(kind),
            groupTitle('밥 시간 알림'),
            for (final kind in PushKind.values.where((k) => k.meal)) row(kind),
          ],
        ),
      ),
    );
  }
}

/// 약관 목록
class TermsListScreen extends StatelessWidget {
  const TermsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      title: '약관 및 정책',
      onLeading: () => context.closeFlow(AppRoutes.my),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: Column(
          children: [
            for (final t in TermsItem.values.where((t) => t.hasDetail))
              SettingsRow(
                title: t.label,
                onTap: () => context.push(AppRoutes.termsDetail(t)),
              ),
          ],
        ),
      ),
    );
  }
}

/// 약관 본문. 전문은 확정 후 넣는다.
class TermsDetailScreen extends StatelessWidget {
  const TermsDetailScreen({super.key, required this.item});

  final TermsItem item;

  @override
  Widget build(BuildContext context) {
    return FlowScaffold(
      title: item.label,
      onLeading: () => context.closeFlow(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s8,
          AppSpace.s20,
          AppSpace.s40,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              item.required ? '필수 동의' : '선택 동의',
              style: AppText.of(
                AppFontSize.label,
                weight: W.bold,
                color: item.required ? AppColors.primaryStrong : AppColors.sub,
              ),
            ),
            const SizedBox(height: AppSpace.s12),
            Container(
              padding: const EdgeInsets.all(AppSpace.cardPad),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(AppRadius.tile),
              ),
              child: Text(
                '약관 전문이 확정되면 이 자리에 들어가요.',
                style: AppText.of(
                  AppFontSize.body,
                  color: AppColors.sub,
                  leading: AppLeading.relaxed,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
