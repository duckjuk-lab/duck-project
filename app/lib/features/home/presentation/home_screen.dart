import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../../pet/presentation/feed_action.dart';
import '../../benefit/application/offerwall.dart';
import '../../quiz/application/quiz.dart';
import '../../redemption/application/catalog.dart';
import '../../rewards/application/ads.dart';
import '../../rewards/application/attendance.dart';
import '../../rewards/application/roulette.dart';
import '../../rewards/application/wallet.dart';
import '../../rewards/presentation/watch_ad.dart';

/// 홈 (시안 Main)
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.viewPaddingOf(context).top;
    return ColoredBox(
      color: AppColors.surface,
      child: Column(
        children: [
          Container(height: topInset, color: AppColors.bg),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: const [
                  _TopArea(),
                  SizedBox(height: AppSpace.s32),
                  _PopularGifticons(),
                  SizedBox(height: AppSpace.s40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopArea extends ConsumerWidget {
  const _TopArea();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: AppColors.bg,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s16,
        AppSpace.s18,
        AppSpace.s16,
        AppSpace.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  // 더기나 말풍선을 누르면 바로 광고 보기
                  child: PlainTap(
                    onTap: () => watchAd(context, ref),
                    child: const MascotBubble(
                      message: '광고 하나 보면 먹이가 $adFood개 생겨요',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s10),
              Pressable(
                onTap: () => context.push(AppRoutes.inbox),
                width: AppSize.iconButton,
                height: AppSize.iconButton,
                radius: AppRadius.pill,
                color: AppColors.surface,
                semanticLabel: '알림',
                child: const Center(
                  child: AppIcon(
                    AppIconData.bell,
                    size: AppIconSize.md,
                    color: AppColors.bell,
                    filled: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
          const SizedBox(
            height: _petRowHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _PetTile()),
                SizedBox(width: AppSpace.s12),
                Expanded(child: _PointTile()),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          const _TodayFoodCard(),
          const SizedBox(height: AppSpace.s16),
          const _AdBanner(),
        ],
      ),
    );
  }
}

class _PetTile extends ConsumerWidget {
  const _PetTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pet = ref.watch(petProvider);
    final food = ref.watch(walletProvider.select((w) => w.food));
    final now = ref.watch(clockProvider)();

    void feed() => feedPet(context, ref);

    return Pressable(
      onTap: () => context.go(AppRoutes.pet),
      color: AppColors.primary,
      radius: AppRadius.cardLg,
      child: LayoutBuilder(
        builder: (context, box) {
          // 좁은 기기(카드 폭 170 미만)에서는 펫 그림이 글자를 덮지 않게 줄여서 아래로
          final narrow = box.maxWidth < _petTileNarrowWidth;
          return Stack(
            children: [
              Positioned(
                right: -10,
                bottom: narrow ? 64 : 66,
                child: Bounce(
                  trigger: pet.fedToday,
                  child: Emoji(pet.species.face, size: narrow ? 84 : 104),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s20,
                  AppSpace.s22,
                  AppSpace.s20,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pet.name,
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.bold,
                        color: AppColors.onPrimarySub,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    FlashText(
                      trigger: pet.fedToday,
                      normal: pet.hunger(now).label,
                      flash: '냠냠!',
                      style: AppText.of(
                        AppFontSize.headline1,
                        weight: W.heavy,
                        color: AppColors.onPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      food == 0 ? '먹이가 없어요' : '먹이 $food개 있어요',
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.semibold,
                        color: AppColors.onPrimarySub,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: AppSpace.s16,
                right: AppSpace.s16,
                bottom: AppSpace.s16,
                child: Pressable(
                  onTap: feed,
                  height: AppSize.buttonSm,
                  radius: AppRadius.button,
                  color: AppColors.surface,
                  child: Center(
                    child: Text(
                      '먹이 주기',
                      style: AppText.of(
                        AppFontSize.bodyLarge,
                        weight: W.heavy,
                        color: AppColors.primaryStrong,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PointTile extends ConsumerWidget {
  const _PointTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final daysToGift = ref.watch(
      attendanceProvider.select((a) => a.daysToGift),
    );
    return Pressable(
      onTap: () => context.go(AppRoutes.my),
      color: AppColors.surface,
      radius: AppRadius.cardLg,
      padding: const EdgeInsets.all(AppSpace.cardPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '내 포인트',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.of(
              AppFontSize.body,
              weight: W.bold,
              color: AppColors.sub,
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUpText(
              value: wallet.points,
              format: formatPoint,
              style: AppText.of(AppFontSize.display2, weight: W.heavy),
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            '오늘 +${formatPoint(wallet.pointsToday)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.of(
              AppFontSize.label,
              weight: W.bold,
              color: AppColors.successText,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(AppSpace.s10),
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
            child: Row(
              children: [
                const Emoji(EmojiAsset.wrappedGift, size: _giftEmojiSize),
                const SizedBox(width: AppSpace.s8),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '선물 상자까지',
                          style: AppText.of(
                            AppFontSize.caption,
                            weight: W.heavy,
                          ),
                        ),
                        Text(
                          daysToGift <= 0 ? '오늘 받을 수 있어요' : '$daysToGift일 남았어요',
                          style: AppText.of(
                            AppFontSize.caption,
                            color: AppColors.sub,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayFoodCard extends ConsumerWidget {
  const _TodayFoodCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    final watched = ref.watch(adProvider.select((a) => a.watchedToday));
    final adDone = watched >= adDailyLimit;
    ref.watch(rouletteProvider);
    final freeSpin = ref.read(rouletteProvider.notifier).hasFreeSpin;
    final quizDone = ref.watch(
      quizProvider(QuizKind.daily).select((q) => q.selected != null),
    );
    final steps = ref.watch(todayStepsProvider);

    void attend() {
      ref.read(attendanceProvider.notifier).attend();
      context.push(AppRoutes.attendanceReward);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s20,
        AppSpace.s20,
        AppSpace.s20,
        AppSpace.s6,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
      ),
      child: Column(
        children: [
          Row(
            children: [
              RingProgress(
                value: watched / adDailyLimit,
                child: const AppIcon(
                  AppIconData.bowl,
                  size: AppIconSize.lg,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpace.s16),
              Expanded(
                child: TitleSub(
                  title: '더기 간식 받기 $watched/$adDailyLimit',
                  sub: adDone
                      ? '오늘 간식을 다 받았어요. 룰렛을 돌려 보세요'
                      : '광고 1번에 먹이 $adFood개와 1~10P',
                  titleStyle: AppText.of(AppFontSize.title4, weight: W.heavy),
                  subStyle: AppText.of(AppFontSize.label, color: AppColors.sub),
                  gap: 4,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
          _MissionRow(
            emoji: EmojiAsset.spiralCalendar,
            tile: AppColors.primaryTint,
            title: '출석체크',
            sub: attendance.attendedToday
                ? '${attendance.streak}일째 출석했어요'
                : '${attendance.nextDay}일째 이어가기',
            trailing: attendance.attendedToday
                ? null
                : SmallPrimaryButton(label: '출석하기', onTap: attend),
            onTap: attendance.attendedToday
                ? () => context.push(AppRoutes.attendanceReward)
                : attend,
          ),
          if (adDone)
            _MissionRow(
              emoji: EmojiAsset.wrappedGift,
              tile: AppColors.tileSky,
              title: '오늘의 룰렛',
              sub: freeSpin ? '무료 1회 남았어요' : '광고 보고 한 번 더',
              trailing: freeSpin
                  ? SmallPrimaryButton(
                      label: '돌리기',
                      onTap: () => context.push(AppRoutes.roulette),
                    )
                  : null,
              onTap: () => context.push(AppRoutes.roulette),
            )
          else
            _MissionRow(
              emoji: EmojiAsset.television,
              tile: AppColors.tileSky,
              title: '광고 보기',
              sub: '먹이 $adFood개 + 1~10P',
              onTap: () => watchAd(context, ref),
            ),
          _MissionRow(
            emoji: EmojiAsset.redQuestionMark,
            tile: AppColors.tileYellow,
            title: '오늘의 퀴즈',
            sub: quizDone ? '오늘 풀었어요' : '아직 안 풀었어요',
            onTap: () => context.push(AppRoutes.quiz(QuizKind.daily)),
          ),
          _MissionRow(
            emoji: EmojiAsset.personWalking,
            tile: AppColors.tileMint,
            title: '걸음 수',
            sub: '${formatNumber(steps)}걸음',
            showDivider: false,
            onTap: () => context.go(AppRoutes.pet),
          ),
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({
    required this.emoji,
    required this.tile,
    required this.title,
    required this.sub,
    required this.onTap,
    this.trailing,
    this.showDivider = true,
  });

  final EmojiAsset emoji;
  final Color tile;
  final String title;
  final String sub;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return DividedRow(
      onTap: onTap,
      showDivider: showDivider,
      child: Row(
        children: [
          EmojiTile(
            emoji: emoji,
            color: tile,
            size: AppSize.tileSm,
            emojiSize: 28,
            radius: AppRadius.tileSm,
          ),
          const SizedBox(width: AppSpace.s14),
          Expanded(
            child: TitleSub(title: title, sub: sub),
          ),
          trailing ??
              const AppIcon(
                AppIconData.chevronRight,
                size: AppIconSize.sm,
                color: AppColors.chevron,
              ),
        ],
      ),
    );
  }
}

class _AdBanner extends StatelessWidget {
  const _AdBanner();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => context.go(AppRoutes.benefit),
      height: _benefitBannerHeight,
      color: AppColors.inverse,
      radius: AppRadius.cardLg,
      semanticLabel:
          '제휴 광고: ${_bannerOffer.title}만 해도 ${formatPoint(_bannerOffer.points)} 적립',
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: _benefitArtWidth,
            child: Container(
              color: AppColors.inverseRaised,
              alignment: Alignment.center,
              child: const Emoji(EmojiAsset.shield, size: _benefitEmojiSize),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s24,
              AppSpace.s22,
              _bannerArtWidth,
              AppSpace.s16,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '펫보험 견적만 받아도\n${formatPoint(_bannerOffer.points)} 적립',
                    maxLines: 2,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: AppText.of(
                      AppFontSize.title3,
                      weight: W.heavy,
                      color: AppColors.onFill,
                      leading: AppLeading.tight,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    '제휴 광고 자리',
                    style: AppText.of(
                      AppFontSize.caption,
                      weight: W.semibold,
                      color: AppColors.onInverseSub,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: AppSpace.s12,
            bottom: AppSpace.s12,
            child: Container(
              height: _badgeHeight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.scrim,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                '1 / 3 +',
                style: AppText.of(
                  AppFontSize.caption2,
                  weight: W.bold,
                  color: AppColors.onFill,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 인기 기프티콘 (가로로 넘기지 않고 한 묶음만)
class _PopularGifticons extends StatelessWidget {
  const _PopularGifticons();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      child: _PopularPage(
        title: '요즘 제일 많이\n바꾸는 기프티콘',
        products: popularGifticons,
        heroAccent: EmojiAsset.hotBeverage,
        heroEmoji: EmojiAsset.cupWithStraw,
      ),
    );
  }
}

class _PopularPage extends StatelessWidget {
  const _PopularPage({
    required this.title,
    required this.products,
    required this.heroEmoji,
    required this.heroAccent,
  });

  final String title;
  final List<Product> products;
  final EmojiAsset heroEmoji;
  final EmojiAsset heroAccent;

  @override
  Widget build(BuildContext context) {
    final top = products.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppText.of(
            AppFontSize.headline3,
            weight: W.heavy,
            leading: AppLeading.tight,
          ),
        ),
        const SizedBox(height: AppSpace.s18),
        Pressable(
          onTap: () => context.push(AppRoutes.exchange(top.id)),
          height: _topProductHeight,
          color: AppColors.primaryTint,
          radius: AppRadius.cardSm,
          semanticLabel: '이번 주 1위 ${top.name} ${formatPoint(top.price)}',
          child: Stack(
            children: [
              Positioned(
                right: AppSpace.s18,
                bottom: AppSpace.s14,
                child: Transform.rotate(
                  angle: -12 * math.pi / 180,
                  child: Emoji(heroEmoji, size: _topProductEmojiSize),
                ),
              ),
              Positioned(
                right: _accentRight,
                bottom: AppSpace.s18,
                child: Emoji(heroAccent, size: _accentEmojiSize),
              ),
              Positioned(
                left: AppSpace.s20,
                top: AppSpace.s20,
                width: _topProductTextWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '이번 주 1위',
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.semibold,
                        color: AppColors.primaryStrong,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      keepAll(noOrphan(top.name)),
                      style: AppText.of(
                        AppFontSize.title3,
                        weight: W.heavy,
                        leading: AppLeading.tight,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s8),
                    Text(
                      formatPoint(top.price),
                      style: AppText.of(
                        AppFontSize.bodyLarge,
                        weight: W.heavy,
                        color: AppColors.primaryStrong,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < products.length; i++)
          DividedRow(
            onTap: () => context.push(AppRoutes.exchange(products[i].id)),
            showDivider: i < products.length - 1,
            child: Row(
              children: [
                EmojiTile(
                  emoji: products[i].emoji,
                  color: products[i].tile,
                  size: AppSize.listThumb,
                  emojiSize: 44,
                  radius: AppRadius.button,
                ),
                const SizedBox(width: AppSpace.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        products[i].category,
                        style: AppText.of(
                          AppFontSize.label,
                          color: AppColors.sub,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        products[i].name,
                        style: AppText.of(
                          AppFontSize.subtitle,
                          weight: W.medium,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        formatPoint(products[i].price),
                        style: AppText.of(AppFontSize.title4, weight: W.heavy),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.s8),
        GrayWideButton(
          label: '더보기',
          semanticLabel: '${title.replaceAll('\n', ' ')} 더보기',
          onTap: () => context.push(AppRoutes.products),
        ),
      ],
    );
  }
}

/// 배너 오른쪽 그림이 차지하는 폭
const _bannerArtWidth = 130.0;

/// 홈 펫 카드가 이 폭보다 좁으면 펫 그림을 줄인다
const _petTileNarrowWidth = 170.0;

/// 펫·먹이 카드 줄 높이
const _petRowHeight = 250.0;

/// 미션 카드 선물 그림
const _giftEmojiSize = 30.0;

/// 혜택 배너
const _benefitBannerHeight = 116.0;
const _benefitArtWidth = 120.0;
const _benefitEmojiSize = 72.0;

/// 그림 위 작은 배지 높이
const _badgeHeight = 24.0;

/// 인기 상품 카드
const _topProductHeight = 200.0;
const _topProductEmojiSize = 132.0;
const _topProductTextWidth = 150.0;

/// 인기 상품 옆 작은 그림
const _accentRight = 120.0;
const _accentEmojiSize = 56.0;

/// 홈 배너에 보여 주는 포인트 충전소 광고
final _bannerOffer = sampleOffers.first;
