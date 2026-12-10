import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/ads/ad_banner_slot.dart';
import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../quiz/application/quiz.dart';
import '../application/offerwall.dart';
import '../../redemption/application/catalog.dart';
import '../../rewards/application/ads.dart';
import '../../rewards/application/attendance.dart';
import '../../rewards/presentation/watch_ad.dart';
import '../../../core/korean.dart';
import '../../../core/design/feedback.dart';

/// 혜택 탭 (시안 Benefit)
class BenefitScreen extends StatelessWidget {
  const BenefitScreen({super.key});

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
                children: [
                  Container(
                    color: AppColors.bg,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.s16,
                      AppSpace.s20,
                      AppSpace.s16,
                      AppSpace.s24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            '혜택',
                            style: AppText.of(
                              AppFontSize.headline2,
                              weight: W.heavy,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.s14),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: MascotBubble(
                            message: '퀴즈 하나 풀면 먹이가 $quizFood개 생겨요',
                          ),
                        ),
                        const SizedBox(height: AppSpace.s14),
                        const SizedBox(
                          height: _missionRowHeight,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _AdTile()),
                              SizedBox(width: AppSpace.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: _QuizTile(
                                        kind: QuizKind.daily,
                                        title: '오늘의 퀴즈',
                                        sub:
                                            '정답이면 ${quizPoints}P + 먹이 $quizFood개',
                                        emoji: EmojiAsset.redQuestionMark,
                                      ),
                                    ),
                                    SizedBox(height: AppSpace.s12),
                                    Expanded(
                                      child: _QuizTile(
                                        kind: QuizKind.brand,
                                        title: '브랜드 퀴즈',
                                        sub:
                                            '정답이면 ${quizPoints}P + 먹이 $quizFood개',
                                        emoji: EmojiAsset.ticket,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpace.s12),
                        const _AttendanceCard(),
                        const SizedBox(height: AppSpace.s12),
                        const _InviteCard(),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.s16,
                      AppSpace.s32,
                      AppSpace.s16,
                      0,
                    ),
                    child: _PointStation(),
                  ),
                  const SizedBox(height: AppSpace.sectionGap),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                    ),
                    child: SectionHeader(
                      title: '포인트로 바로 사는 제휴 상품',
                      onTap: () => context.push(AppRoutes.products),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s16),
                  const _PartnerProducts(),
                  const SizedBox(height: AppSpace.sectionGap),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                    ),
                    child: SectionHeader(
                      title: '덕분에 거쳐서 쇼핑하면 적립',
                      onTap: () => showComingSoon(context),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s18),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: AppSpace.s16),
                    child: _Cashback(),
                  ),
                  const SizedBox(height: AppSpace.s40),
                  const AdBannerSlot(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 광고 보고 포인트 받기. 다음 시청까지 남은 시간을 1초마다 갱신한다.
class _AdTile extends ConsumerStatefulWidget {
  const _AdTile();

  @override
  ConsumerState<_AdTile> createState() => _AdTileState();
}

class _AdTileState extends ConsumerState<_AdTile> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(_tick, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = ref.watch(adProvider);
    final now = ref.watch(clockProvider)();
    final remaining = ad.remaining(now);
    final ready = !ad.reachedLimit && remaining == Duration.zero;

    final status = ad.reachedLimit
        ? '오늘은 다 봤어요'
        : ready
        ? '지금 볼 수 있어요'
        : '${remaining.inMinutes}분 ${remaining.inSeconds % 60}초 뒤 다시 보기';

    void onButton() {
      if (ready) {
        watchAd(context, ref);
      } else {
        // 버튼 글자가 "되면 알려주세요" 라서 시간 대신 알림 안내
        showToast(context, '다시 볼 수 있을 때 알려드릴게요');
      }
    }

    return Pressable(
      onTap: ready ? onButton : null,
      color: AppColors.primary,
      radius: AppRadius.cardLg,
      child: Stack(
        children: [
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
                  '광고 보고\n포인트 받기',
                  style: AppText.of(
                    AppFontSize.headline3,
                    weight: W.heavy,
                    color: AppColors.onPrimary,
                    leading: AppLeading.tight,
                  ),
                ),
                const SizedBox(height: AppSpace.s6),
                Text(
                  keepAll('오늘 $adDailyLimit번 중 ${ad.watchedToday}번 봤어요'),
                  semanticsLabel: '오늘 $adDailyLimit번 중 ${ad.watchedToday}번 봤어요',
                  style: AppText.of(
                    AppFontSize.label,
                    weight: W.semibold,
                    color: AppColors.onPrimarySub,
                    leading: AppLeading.normal,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: AppSpace.s20,
            right: AppSpace.s8,
            bottom: _adTextBottom,
            child: Text(
              status,
              style: AppText.of(
                AppFontSize.label,
                weight: W.bold,
                color: AppColors.onPrimary,
              ),
            ),
          ),
          Positioned(
            left: AppSpace.s20,
            right: AppSpace.s20,
            bottom: AppSpace.s18,
            child: Pressable(
              onTap: ad.reachedLimit ? null : onButton,
              height: _adButtonHeight,
              radius: AppRadius.input,
              color: AppColors.surface,
              child: Center(
                child: Text(
                  ad.reachedLimit
                      ? '내일 다시 볼 수 있어요'
                      : ready
                      ? '광고 보기'
                      : '되면 알려주세요',
                  style: AppText.of(
                    AppFontSize.body,
                    weight: W.heavy,
                    color: AppColors.primaryStrong,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizTile extends ConsumerWidget {
  const _QuizTile({
    required this.kind,
    required this.title,
    required this.sub,
    required this.emoji,
  });

  final QuizKind kind;
  final String title;
  final String sub;
  final EmojiAsset emoji;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final solved = ref.watch(
      quizProvider(kind).select((q) => q.selected != null),
    );
    return Pressable(
      onTap: () => context.push(AppRoutes.quiz(kind)),
      color: AppColors.surface,
      radius: AppRadius.cardLg,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s18,
              AppSpace.s18,
              AppSpace.s18,
              AppSpace.s44,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: TitleSub(
                title: title,
                sub: solved ? '오늘 풀었어요' : sub,
                titleStyle: AppText.of(AppFontSize.title4, weight: W.heavy),
                gap: 4,
              ),
            ),
          ),
          Positioned(
            right: AppSpace.s12,
            bottom: AppSpace.s12,
            child: solved
                ? Container(
                    width: _solvedBadgeSize,
                    height: _solvedBadgeSize,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryTint,
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(
                      AppIconData.check,
                      size: AppIconSize.sm,
                      color: AppColors.primary,
                      strokeWidth: AppIconStroke.bold,
                    ),
                  )
                : Emoji(emoji, size: _quizEmojiSize),
          ),
        ],
      ),
    );
  }
}

/// 친구 초대 (친구 3일 출석 → 나 300P, 친구 먹이 300개)
class _InviteCard extends StatelessWidget {
  const _InviteCard();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => context.push(AppRoutes.invite),
      color: AppColors.surface,
      radius: AppRadius.cardLg,
      padding: const EdgeInsets.all(AppSpace.cardPad),
      child: Row(
        children: [
          const EmojiTile(
            emoji: EmojiAsset.wrappedGift,
            color: AppColors.tileRose,
            size: _inviteTileSize,
            emojiSize: 28,
            radius: AppRadius.tile,
          ),
          const SizedBox(width: AppSpace.s14),
          Expanded(
            child: TitleSub(
              title: '친구 초대하고 ${formatPoint(inviterPoints)}',
              sub: '친구가 $inviteAttendDays일 출석하면 친구도 먹이 $inviteeFood개',
            ),
          ),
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

class _AttendanceCard extends ConsumerWidget {
  const _AttendanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendance = ref.watch(attendanceProvider);
    return Pressable(
      onTap: () {
        ref.read(attendanceProvider.notifier).attend();
        context.push(AppRoutes.attendanceReward);
      },
      color: AppColors.surface,
      radius: AppRadius.cardLg,
      padding: const EdgeInsets.all(AppSpace.cardPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  '출석체크',
                  style: AppText.of(AppFontSize.title4, weight: W.heavy),
                ),
              ),
              const SizedBox(width: AppSpace.s8),
              Flexible(
                child: Text(
                  keepAll(
                    '매일 ${attendancePoints}P, $attendanceCycle일째엔 ${attendanceGiftPoints}P 상자',
                  ),
                  semanticsLabel:
                      '매일 ${attendancePoints}P, $attendanceCycle일째엔 ${attendanceGiftPoints}P 상자',
                  textAlign: TextAlign.right,
                  style: AppText.of(AppFontSize.label, color: AppColors.sub),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var day = 1; day <= attendanceCycle; day++)
                Column(
                  children: [
                    AttendanceStamp(
                      size: _stampSize,
                      state: day == attendanceCycle
                          ? StampState.gift
                          : day <= attendance.streak
                          ? StampState.done
                          : StampState.upcoming,
                      upcomingLabel: '${attendancePoints}P',
                    ),
                    const SizedBox(height: AppSpace.s4),
                    Text(
                      '$day일',
                      style: day == attendanceCycle
                          ? AppText.of(
                              AppFontSize.caption2,
                              weight: W.bold,
                              color: AppColors.primaryStrong,
                            )
                          : AppText.of(
                              AppFontSize.caption2,
                              color: AppColors.sub,
                            ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 포인트 충전소 (오퍼월). 포인트만 준다.
class _PointStation extends StatelessWidget {
  const _PointStation();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '포인트 충전소',
          style: AppText.of(
            AppFontSize.headline3,
            weight: W.heavy,
            leading: AppLeading.tight,
          ),
        ),
        const SizedBox(height: AppSpace.s4),
        Text(
          '앱 설치·회원가입 같은 미션을 하면 포인트를 받아요',
          style: AppText.of(AppFontSize.label, color: AppColors.sub),
        ),
        const SizedBox(height: AppSpace.s8),
        for (final m in sampleOffers)
          DividedRow(
            onTap: () => showComingSoon(context),
            showDivider: m != sampleOffers.last,
            child: Row(
              children: [
                EmojiTile(
                  emoji: m.emoji,
                  color: m.tile,
                  size: _missionTileSize,
                  emojiSize: 40,
                  radius: AppRadius.tile,
                ),
                const SizedBox(width: AppSpace.s16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.hint,
                        style: AppText.of(
                          AppFontSize.label,
                          color: AppColors.sub,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        m.title,
                        style: AppText.of(
                          AppFontSize.subtitle,
                          weight: W.semibold,
                        ),
                      ),
                      const SizedBox(height: AppSpace.s2),
                      Text(
                        '+${formatPoint(m.points)}',
                        style: AppText.of(
                          AppFontSize.title4,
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
        const SizedBox(height: AppSpace.s8),
        GrayWideButton(label: '충전소 더보기', onTap: () => showComingSoon(context)),
      ],
    );
  }
}

class _PartnerProducts extends StatelessWidget {
  const _PartnerProducts();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in partnerProducts) ...[
            PlainTap(
              onTap: () => context.push(AppRoutes.exchange(p.id)),
              child: SizedBox(
                width: _productTileSize,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EmojiTile(
                      emoji: p.emoji,
                      color: p.tile,
                      size: _productTileSize,
                      emojiSize: 84,
                      radius: AppRadius.cardSm,
                    ),
                    const SizedBox(height: AppSpace.s10),
                    Text(
                      p.name.replaceFirst(RegExp(r' T$'), ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.of(AppFontSize.body, weight: W.medium),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    Text(
                      formatPoint(p.price),
                      style: AppText.of(AppFontSize.title5, weight: W.heavy),
                    ),
                  ],
                ),
              ),
            ),
            if (p != partnerProducts.last) const SizedBox(width: AppSpace.s12),
          ],
        ],
      ),
    );
  }
}

class _Cashback extends StatelessWidget {
  const _Cashback();

  static const _items = [
    (
      emoji: EmojiAsset.bone,
      tile: AppColors.onPrimarySub,
      label: '반려용품',
      rate: 5,
    ),
    (
      emoji: EmojiAsset.hotBeverage,
      tile: AppColors.tileLatte,
      label: '커피',
      rate: 3,
    ),
    (
      emoji: EmojiAsset.convenienceStore,
      tile: AppColors.tilePowder,
      label: '편의점',
      rate: 2,
    ),
    (
      emoji: EmojiAsset.airplane,
      tile: AppColors.tileMint,
      label: '여행',
      rate: 6,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final item in _items)
          Expanded(
            child: PlainTap(
              onTap: () => showComingSoon(context),
              child: Column(
                children: [
                  EmojiCircle(
                    emoji: item.emoji,
                    color: item.tile,
                    size: _itemCircleSize,
                    emojiSize: 40,
                  ),
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    item.label,
                    style: AppText.of(AppFontSize.body, weight: W.bold),
                  ),
                  Text(
                    '최대 ${item.rate}%',
                    style: AppText.of(
                      AppFontSize.caption,
                      weight: W.bold,
                      color: AppColors.primaryStrong,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// 미션 줄 높이
const _missionRowHeight = 268.0;

/// 광고 남은 시간 갱신 주기
const _tick = Duration(seconds: 1);

/// 광고 카드 글자 아래 여백 (버튼 자리)
const _adTextBottom = 74.0;
const _adButtonHeight = 40.0;

/// 푼 퀴즈 표시 원
const _solvedBadgeSize = 32.0;

/// 퀴즈 카드 그림
const _quizEmojiSize = 36.0;

/// 출석 도장
const _stampSize = 38.0;

/// 미션 타일
const _missionTileSize = 64.0;

/// 상품 타일
const _productTileSize = 140.0;

/// 아이템 원
const _itemCircleSize = 68.0;

/// 친구 초대 카드 그림
const _inviteTileSize = 48.0;
