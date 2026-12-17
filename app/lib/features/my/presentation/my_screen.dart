import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/ads/ad_banner_slot.dart';
import '../../../core/auth/auth_repository.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/session/session.dart';
import '../../../core/clock.dart';
import '../../pet/application/pet.dart';
import '../application/my_record.dart';
import '../../redemption/application/catalog.dart';
import '../../rewards/application/wallet.dart';
import '../../settings/application/notification_prefs.dart';
import '../application/badges.dart';
import '../../../core/design/emoji.dart';
import '../../onboarding/application/real_pet.dart';
import '../application/our_pet.dart';
import 'our_pet_screen.dart';

/// MY 탭 (시안 My)
class MyScreen extends ConsumerWidget {
  const MyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final pet = ref.watch(petProvider);
    final account = ref.watch(accountProvider);
    final now = ref.watch(clockProvider)();
    final expiringCoupons = ref.watch(
      couponProvider.select(
        (c) => c.coupons.where((x) => x.expiringSoon(now)).length,
      ),
    );

    void openCoupons() => context.push(AppRoutes.coupons);

    return ColoredBox(
      color: AppColors.surface,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: _headerHeight,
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
                    right: AppSpace.s12,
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
                              size: _petCircleSize,
                              emojiSize: 42,
                            ),
                            const SizedBox(width: AppSpace.s16),
                            Expanded(
                              child: TitleSub(
                                title: account?.name ?? '덕분 회원',
                                sub: switch (account?.provider) {
                                  SocialProvider.google => '구글로 가입했어요',
                                  SocialProvider.kakao => '카카오로 가입했어요',
                                  null => '로그인했어요',
                                },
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
                            const AppIcon(
                              AppIconData.chevronRight,
                              size: AppIconSize.lg,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s20),
                    // 포인트
                    _Padded(
                      Container(
                        padding: const EdgeInsets.all(AppSpace.cardPad),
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
                                  if (wallet.hasExpiring)
                                    Text(
                                      '${formatPoint(wallet.expiringPoints)}는 '
                                      '${wallet.expiringOn!.month}월 ${wallet.expiringOn!.day}일에 사라져요',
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
                              height: AppSize.buttonMd,
                              radius: AppRadius.button,
                              fontSize: AppFontSize.bodyLarge,
                              horizontalPadding: 18,
                              onTap: () => context.push(AppRoutes.products),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s12),
                    _Padded(
                      _MyRecord(
                        days: pet.daysTogether(now),
                        coupons: ref.watch(
                          couponProvider.select((c) => c.coupons.length),
                        ),
                        earned: ref.watch(earnedPointsProvider).value,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s24),
                    _QuickLinks(
                      onCoupons: openCoupons,
                      expiringCoupons: expiringCoupons,
                    ),
                    const SizedBox(height: AppSpace.s24),
                    _Padded(_Pets(pet: pet)),
                    const SizedBox(height: AppSpace.s14),
                    const _Padded(_BadgeEntry()),
                    const SizedBox(height: AppSpace.s24),
                    const _Padded(_Menu()),
                    const SizedBox(height: AppSpace.s24),
                    const AdBannerSlot(),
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

/// 배지 진열장 입구: 받은 배지 수와 최근 받은 배지 몇 개
class _BadgeEntry extends ConsumerWidget {
  const _BadgeEntry();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final earned = ref.watch(badgesProvider);
    final shown = AchievementBadge.values.where(earned.contains).take(3);
    return Pressable(
      onTap: () => context.push(AppRoutes.badges),
      color: AppColors.bg,
      radius: AppRadius.card,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s16,
        vertical: AppSpace.s14,
      ),
      semanticLabel: '배지 진열장, ${earned.length}개 받았어요',
      child: Row(
        children: [
          Text(
            '배지 진열장',
            style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
          ),
          const SizedBox(width: AppSpace.s8),
          Text(
            '${earned.length}/${AchievementBadge.values.length}',
            style: AppText.of(
              AppFontSize.body,
              weight: W.bold,
              color: AppColors.primaryStrong,
            ),
          ),
          // 좁은 화면·큰 글씨에서는 배지 그림을 줄여 맞춘다
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    for (final b in shown) ...[
                      Emoji(b.emoji, size: AppIconSize.md),
                      const SizedBox(width: AppSpace.s2),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s4),
          const AppIcon(
            AppIconData.chevronRight,
            size: AppIconSize.sm,
            color: AppColors.sub,
          ),
        ],
      ),
    );
  }
}

/// 나의 기록: 함께한 날 · 받은 기프티콘 · 모은 포인트 (기획서 3-10)
class _MyRecord extends StatelessWidget {
  const _MyRecord({
    required this.days,
    required this.coupons,
    required this.earned,
  });

  /// 펫을 데려온 날부터. 모르면 null
  final int? days;
  final int coupons;

  /// 지금까지 모은 포인트. 못 읽으면 null
  final int? earned;

  @override
  Widget build(BuildContext context) {
    Widget cell(String label, String value) => Expanded(
      child: Semantics(
        container: true,
        label: '$label $value',
        excludeSemantics: true,
        child: Column(
          children: [
            Text(
              value,
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(
              label,
              style: AppText.of(AppFontSize.caption, color: AppColors.sub),
            ),
          ],
        ),
      ),
    );

    final d = days;
    final e = earned;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Row(
        children: [
          cell('함께한 날', d == null ? '-' : '$d일'),
          cell('받은 기프티콘', '$coupons개'),
          cell('모은 포인트', e == null ? '-' : formatPoint(e)),
        ],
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
  const _QuickLinks({required this.onCoupons, required this.expiringCoupons});

  final VoidCallback onCoupons;

  /// 7일 안에 만료되는 기프티콘 수 (빨간 점 + "곧 만료 n개")
  final int expiringCoupons;

  @override
  Widget build(BuildContext context) {
    Widget link(
      AppIconData icon,
      String label,
      VoidCallback onTap, {
      String? alert,
    }) => Expanded(
      child: Pressable(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
        radius: AppRadius.button,
        semanticLabel: alert == null ? null : '$label, $alert',
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AppIcon(
                  icon,
                  size: AppIconSize.xxl,
                  strokeWidth: AppIconStroke.light,
                ),
                if (alert != null)
                  const Positioned(
                    top: -2,
                    right: -4,
                    child: SizedBox.square(
                      dimension: _alertDotSize,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            Text(label, style: AppText.of(AppFontSize.body, weight: W.bold)),
            if (alert != null)
              Text(
                alert,
                style: AppText.of(
                  AppFontSize.caption,
                  weight: W.bold,
                  color: AppColors.wrongText,
                ),
              ),
          ],
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(0, AppSpace.s20, 0, AppSpace.s24),
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: AppColors.bg, width: _sectionBandWidth),
        ),
      ),
      child: Row(
        children: [
          link(
            AppIconData.ticket,
            '기프티콘함',
            onCoupons,
            alert: expiringCoupons > 0 ? '곧 만료 $expiringCoupons개' : null,
          ),
          link(
            AppIconData.calendarCheck,
            '포인트 내역',
            () => context.push(AppRoutes.points),
          ),
          link(AppIconData.paw, '도감', () => context.push(AppRoutes.dex)),
        ],
      ),
    );
  }
}

/// 우리 아이들 카드: 등록 전엔 등록 권하기, 등록 뒤엔 사진·이름·다음 생일 (기획서 3-10)
class _OurPetCard extends ConsumerWidget {
  const _OurPetCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pet = ref.watch(realPetProvider);
    final extra = ref.watch(ourPetProvider);
    final now = ref.watch(clockProvider)();
    void open() => context.push(AppRoutes.ourPet);

    if (pet == null || !pet.hasPet) {
      return PlainTap(
        onTap: open,
        child: DashedBorderBox(
          child: SizedBox(
            height: AppSize.listRow,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s18),
              child: Row(
                children: [
                  const AppIcon(
                    AppIconData.plus,
                    size: AppIconSize.md,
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
      );
    }

    final days = extra.daysToBirthday(now);
    return Pressable(
      onTap: open,
      color: AppColors.bg,
      radius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpace.s14),
      child: Row(
        children: [
          OurPetAvatar(
            kind: pet.kind,
            photoPath: extra.photoPath,
            size: _petCircleSmSize,
          ),
          const SizedBox(width: AppSpace.s14),
          Expanded(
            child: TitleSub(
              title: pet.name ?? '우리 아이',
              sub: days == null
                  ? '생일을 알려 주시면 챙겨 드려요'
                  : days == 0
                  ? '오늘 생일이에요!'
                  : '생일까지 $days일',
              titleStyle: AppText.of(AppFontSize.bodyLarge, weight: W.heavy),
              gap: 0,
            ),
          ),
          const AppIcon(
            AppIconData.chevronRight,
            size: AppIconSize.sm,
            color: AppColors.sub,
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
                size: _petCircleSmSize,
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
                size: AppIconSize.sm,
                color: AppColors.sub,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s10),
        const _OurPetCard(),
      ],
    );
  }
}

class _Menu extends ConsumerWidget {
  const _Menu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pushCount = ref.watch(notificationPrefsProvider).length;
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
          AppIcon(icon, size: AppIconSize.lg, strokeWidth: AppIconStroke.light),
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
          notificationSummary(pushCount),
          true,
          AppRoutes.notificationSettings,
        ),
        item(AppIconData.notice, '공지사항', '', true, AppRoutes.notices),
        item(AppIconData.person, '고객센터', '', false, AppRoutes.support),
      ],
    );
  }
}

/// MY 헤더 높이
const _headerHeight = 64.0;

/// 프로필 펫 원
const _petCircleSize = 64.0;

/// 섹션 사이 회색 띠
const _sectionBandWidth = 10.0;

/// 펫 목록 원
const _petCircleSmSize = 52.0;

/// 기프티콘 곧 만료 빨간 점
const _alertDotSize = 8.0;
