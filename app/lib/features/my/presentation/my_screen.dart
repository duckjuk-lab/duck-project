import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../pet/application/pet.dart';
import '../../rewards/application/wallet.dart';

/// 초대 코드 (예시)
const _inviteCode = 'CHOCO27';

/// MY 탭 (시안 My)
class MyScreen extends ConsumerWidget {
  const MyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final pet = ref.watch(petProvider);

    void openCoupons() => context.push(AppRoutes.coupons);

    return ColoredBox(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 64,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.line)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'MY',
                      style: AppText.of(AppFontSize.title3, weight: W.heavy),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    child: HeaderIconButton(
                      icon: AppIconData.settings,
                      label: '설정',
                      onTap: () => context.push(AppRoutes.settings),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(
                  top: AppSpace.s24,
                  bottom: AppSpace.s40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 프로필
                    _Padded(
                      Pressable(
                        onTap: () => showComingSoon(context),
                        child: Row(
                          children: [
                            EmojiCircle(
                              emoji: pet.species.face,
                              color: AppColors.primarySoft,
                              size: 64,
                              emojiSize: 42,
                            ),
                            const SizedBox(width: AppSpace.s16),
                            Expanded(
                              child: TitleSub(
                                title: '김덕분',
                                sub: '카카오로 가입했어요',
                                titleStyle: AppText.of(
                                  AppFontSize.title3,
                                  weight: W.heavy,
                                ),
                                subStyle: AppText.of(
                                  AppFontSize.body,
                                  color: AppColors.sub,
                                ),
                              ),
                            ),
                            const AppIcon(AppIconData.chevronRight, size: 26),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s20),
                    // 포인트
                    _Padded(
                      Container(
                        padding: const EdgeInsets.all(AppSpace.s20),
                        decoration: BoxDecoration(
                          color: AppColors.bg,
                          borderRadius: BorderRadius.circular(AppRadius.cardLg),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '내 포인트',
                                    style: AppText.of(
                                      AppFontSize.body,
                                      weight: W.semibold,
                                      color: AppColors.sub,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.s2),
                                  CountUpText(
                                    value: wallet.points,
                                    format: formatPoint,
                                    style: AppText.of(
                                      AppFontSize.display2,
                                      weight: W.heavy,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpace.s4),
                                  Text(
                                    '${formatPoint(wallet.expiringPoints)}는 '
                                    '${wallet.expiringOn.month}월 ${wallet.expiringOn.day}일에 사라져요',
                                    style: AppText.of(
                                      AppFontSize.caption,
                                      color: AppColors.sub,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SmallPrimaryButton(
                              label: '교환하기',
                              height: 48,
                              radius: AppRadius.button,
                              fontSize: AppFontSize.bodyLarge,
                              horizontalPadding: 18,
                              onTap: () => context.push(AppRoutes.products),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s24),
                    _QuickLinks(onCoupons: openCoupons),
                    const SizedBox(height: AppSpace.s24),
                    _Padded(_Pets(pet: pet)),
                    const SizedBox(height: AppSpace.s24),
                    const _Padded(_InviteCard()),
                    const SizedBox(height: AppSpace.s16),
                    const _Padded(_Menu()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
    child: child,
  );
}

class _QuickLinks extends StatelessWidget {
  const _QuickLinks({required this.onCoupons});

  final VoidCallback onCoupons;

  @override
  Widget build(BuildContext context) {
    Widget link(AppIconData icon, String label, VoidCallback onTap) => Expanded(
      child: Pressable(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
        radius: AppRadius.button,
        child: Column(
          children: [
            AppIcon(icon, size: 34, strokeWidth: 1.6),
            const SizedBox(height: AppSpace.s8),
            Text(label, style: AppText.of(AppFontSize.body, weight: W.bold)),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(0, AppSpace.s20, 0, AppSpace.s24),
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.bg, width: 10),
        ),
      ),
      child: Row(
        children: [
          link(AppIconData.ticket, '기프티콘함', onCoupons),
          link(
            AppIconData.calendarCheck,
            '포인트 내역',
            () => context.push(AppRoutes.points),
          ),
        ],
      ),
    );
  }
}

class _Pets extends StatelessWidget {
  const _Pets({required this.pet});

  final PetState pet;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('우리 아이들', style: AppText.of(AppFontSize.title4, weight: W.heavy)),
        const SizedBox(height: AppSpace.s14),
        Pressable(
          onTap: () => context.go(AppRoutes.pet),
          color: AppColors.bg,
          radius: AppRadius.card,
          padding: const EdgeInsets.all(AppSpace.s14),
          child: Row(
            children: [
              EmojiCircle(
                emoji: pet.species.face,
                color: AppColors.primarySoft,
                size: 52,
                emojiSize: 46,
              ),
              const SizedBox(width: AppSpace.s14),
              Expanded(
                child: TitleSub(
                  title: pet.name,
                  sub: '덕분에에서 키우는 ${pet.species.label}, ${pet.stage}단계',
                  titleStyle: AppText.of(
                    AppFontSize.bodyLarge,
                    weight: W.heavy,
                  ),
                  gap: 0,
                ),
              ),
              const AppIcon(
                AppIconData.chevronRight,
                size: 20,
                color: AppColors.sub,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s10),
        PlainTap(
          onTap: () => showComingSoon(context),
          child: DashedBorderBox(
            child: SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s18),
                child: Row(
                  children: [
                    const AppIcon(
                      AppIconData.plus,
                      size: 22,
                      color: AppColors.placeholder,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    Expanded(
                      child: Text(
                        '함께 사는 반려동물 등록하고 맞춤 상품 받기',
                        style: AppText.of(
                          AppFontSize.body,
                          weight: W.semibold,
                          color: AppColors.sub,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s20),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '친구를 부르면\n둘 다 1,000P',
            style: AppText.of(
              AppFontSize.title3,
              weight: W.heavy,
              lineHeight: 28,
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            '친구가 첫 출석을 하면 바로 들어와요',
            style: AppText.of(AppFontSize.label, color: AppColors.sub),
          ),
          const SizedBox(height: AppSpace.s16),
          Container(
            height: 52,
            padding: const EdgeInsets.fromLTRB(AppSpace.s16, 0, AppSpace.s8, 0),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Row(
              children: [
                Text(
                  '내 코드',
                  style: AppText.of(AppFontSize.caption, color: AppColors.sub),
                ),
                const SizedBox(width: AppSpace.s10),
                Expanded(
                  child: Text(
                    _inviteCode,
                    style: AppText.of(
                      AppFontSize.title4,
                      weight: W.heavy,
                      letterSpacingEm: 0,
                    ).copyWith(letterSpacing: 1),
                  ),
                ),
                SmallPrimaryButton(
                  label: '초대하기',
                  height: 38,
                  onTap: () {
                    Clipboard.setData(const ClipboardData(text: _inviteCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('초대 코드를 복사했어요'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu();

  @override
  Widget build(BuildContext context) {
    Widget item(
      AppIconData icon,
      String label,
      String trailing,
      bool divider,
      String route,
    ) => DividedRow(
      onTap: () => context.push(route),
      showDivider: divider,
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s18),
      child: Row(
        children: [
          AppIcon(icon, size: 24, strokeWidth: 1.8),
          const SizedBox(width: AppSpace.s16),
          Expanded(child: Text(label, style: AppText.of(AppFontSize.subtitle))),
          Text(
            trailing,
            style: AppText.of(AppFontSize.label, color: AppColors.sub),
          ),
        ],
      ),
    );

    return Column(
      children: [
        item(
          AppIconData.bell,
          '알림 설정',
          '하루 최대 3번',
          true,
          AppRoutes.notificationSettings,
        ),
        item(AppIconData.notice, '공지사항', '', false, AppRoutes.notices),
      ],
    );
  }
}
