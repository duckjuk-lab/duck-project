import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../pet/application/pet.dart';
import '../../redemption/application/catalog.dart';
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
    final coupons = ref.watch(couponProvider.select((c) => c.coupons));

    void openCoupons() {
      if (coupons.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('아직 교환한 기프티콘이 없어요'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      context.push(AppRoutes.coupon(coupons.first.id));
    }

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
                  Text('MY', style: AppText.of(20, weight: W.heavy)),
                  Positioned(
                    right: 12,
                    child: HeaderIconButton(
                      icon: AppIconData.settings,
                      label: '설정',
                      onTap: () => showComingSoon(context),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 24, bottom: 40),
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
                              color: AppColors.onPrimarySub,
                              size: 64,
                              emojiSize: 42,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: TitleSub(
                                title: '김덕분',
                                sub: '카카오로 가입했어요',
                                titleStyle: AppText.of(20, weight: W.heavy),
                                subStyle: AppText.of(15, color: AppColors.sub),
                              ),
                            ),
                            const AppIcon(AppIconData.chevronRight, size: 26),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // 포인트
                    _Padded(
                      Container(
                        padding: const EdgeInsets.all(20),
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
                                      15,
                                      weight: W.semibold,
                                      color: AppColors.sub,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    formatPoint(wallet.points),
                                    style: AppText.of(30, weight: W.heavy),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${formatPoint(wallet.expiringPoints)}는 '
                                    '${wallet.expiringOn.month}월 ${wallet.expiringOn.day}일에 사라져요',
                                    style: AppText.of(13, color: AppColors.sub),
                                  ),
                                ],
                              ),
                            ),
                            SmallPrimaryButton(
                              label: '교환하기',
                              height: 48,
                              radius: AppRadius.button,
                              fontSize: 16,
                              horizontalPadding: 18,
                              onTap: () => context.go(AppRoutes.benefit),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _QuickLinks(onCoupons: openCoupons),
                    const SizedBox(height: 24),
                    _Padded(_Pets(pet: pet)),
                    const SizedBox(height: 24),
                    const _Padded(_InviteCard()),
                    const SizedBox(height: 16),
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
    padding: const EdgeInsets.symmetric(horizontal: 20),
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
        padding: const EdgeInsets.symmetric(vertical: 4),
        radius: AppRadius.button,
        child: Column(
          children: [
            AppIcon(icon, size: 34, strokeWidth: 1.6),
            const SizedBox(height: 8),
            Text(label, style: AppText.of(15, weight: W.bold)),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 24),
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
            () => showComingSoon(context),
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
        Text('우리 아이들', style: AppText.of(19, weight: W.heavy)),
        const SizedBox(height: 14),
        Pressable(
          onTap: () => context.go(AppRoutes.pet),
          color: AppColors.bg,
          radius: AppRadius.card,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              EmojiCircle(
                emoji: pet.species.face,
                color: AppColors.onPrimarySub,
                size: 52,
                emojiSize: 46,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: TitleSub(
                  title: pet.name,
                  sub: '덕분에에서 키우는 ${pet.species.label}, ${pet.stage}단계',
                  titleStyle: AppText.of(16, weight: W.heavy),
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
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => showComingSoon(context),
          child: DashedBorderBox(
            child: SizedBox(
              height: 64,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    const AppIcon(
                      AppIconData.plus,
                      size: 22,
                      color: AppColors.placeholder,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '함께 사는 반려동물 등록하고 맞춤 상품 받기',
                        style: AppText.of(
                          15,
                          weight: W.semibold,
                          color: AppColors.placeholder,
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '친구를 부르면\n둘 다 1,000P',
            style: AppText.of(20, weight: W.heavy, lineHeight: 28),
          ),
          const SizedBox(height: 6),
          Text(
            '친구가 첫 출석을 하면 바로 들어와요',
            style: AppText.of(14, color: AppColors.sub),
          ),
          const SizedBox(height: 16),
          Container(
            height: 52,
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Row(
              children: [
                Text('내 코드', style: AppText.of(13, color: AppColors.sub)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _inviteCode,
                    style: AppText.of(
                      19,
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
    ) => DividedRow(
      onTap: () => showComingSoon(context),
      showDivider: divider,
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          AppIcon(icon, size: 24, strokeWidth: 1.8),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: AppText.of(17))),
          Text(trailing, style: AppText.of(14, color: AppColors.sub)),
        ],
      ),
    );

    return Column(
      children: [
        item(AppIconData.bell, '알림 설정', '하루 최대 3번', true),
        item(AppIconData.notice, '공지사항', '', false),
      ],
    );
  }
}
