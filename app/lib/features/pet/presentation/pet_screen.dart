import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../quiz/application/quiz.dart';
import '../../rewards/application/wallet.dart';
import '../application/pet.dart';
import 'feed_action.dart';

/// 펫 탭 (시안 Pet): 방, 먹이 주기, 오늘 미션, 꾸미기
class PetScreen extends ConsumerWidget {
  const PetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final pet = ref.watch(petProvider);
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
                            '${pet.name}의 방',
                            style: AppText.of(
                              AppFontSize.headline2,
                              weight: W.heavy,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.s12),
                        const _Room(),
                        const SizedBox(height: AppSpace.s12),
                        const _ActionButtons(),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.s20,
                      AppSpace.s24,
                      AppSpace.s20,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _GoalCard(days: pet.daysToFullyGrown),
                        const SizedBox(height: AppSpace.s32),
                        Text(
                          '오늘 ${pet.name} 미션',
                          style: AppText.of(
                            AppFontSize.title2,
                            weight: W.heavy,
                          ),
                        ),
                        const _Missions(),
                        const SizedBox(height: AppSpace.s36),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                '${pet.name} 꾸미기',
                                style: AppText.of(
                                  AppFontSize.title2,
                                  weight: W.heavy,
                                ),
                              ),
                            ),
                            PlainTap(
                              onTap: () => showComingSoon(context),
                              child: Text(
                                '전체 보기',
                                style: AppText.of(
                                  AppFontSize.label,
                                  color: AppColors.sub,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.s14),
                      ],
                    ),
                  ),
                  const _DecorList(),
                  const SizedBox(height: AppSpace.s40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Room extends ConsumerWidget {
  const _Room();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pet = ref.watch(petProvider);
    final foodToday = ref.watch(walletProvider.select((w) => w.foodToday));
    final now = ref.watch(clockProvider)();
    final hunger = pet.hunger(now);
    final hoursAgo = now.difference(pet.lastFedAt).inHours;
    final foodLeft = math.max(0, dailyFoodGoal - foodToday);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.cardLg),
      child: SizedBox(
        height: 360,
        child: LayoutBuilder(
          builder: (context, c) {
            final mid = c.maxWidth / 2;
            return Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: AppColors.tilePowder),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 128,
                  child: ColoredBox(color: AppColors.roomFloor),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 128,
                  height: 6,
                  child: ColoredBox(color: AppColors.roomFloorEdge),
                ),
                const Positioned(
                  left: 24,
                  top: 72,
                  child: Emoji(EmojiAsset.window, size: 100),
                ),
                const Positioned(
                  right: 22,
                  bottom: 112,
                  child: Emoji(EmojiAsset.pottedPlant, size: 78),
                ),
                Positioned(
                  left: mid - 110,
                  bottom: 40,
                  width: 220,
                  height: 44,
                  child: const DecoratedBox(
                    decoration: ShapeDecoration(
                      color: AppColors.roomRug,
                      shape: OvalBorder(),
                    ),
                  ),
                ),
                Positioned(
                  left: mid - 88,
                  bottom: 46,
                  child: Bounce(
                    trigger: pet.fedToday,
                    child: Emoji(
                      pet.species.body,
                      size: 176,
                      semanticLabel: pet.name,
                    ),
                  ),
                ),
                const Positioned(
                  right: 26,
                  bottom: 22,
                  child: Emoji(
                    EmojiAsset.bowlWithSpoon,
                    size: 56,
                    semanticLabel: '밥그릇',
                  ),
                ),
                // 성장 단계
                Positioned(
                  left: 16,
                  right: 16,
                  top: 16,
                  height: 44,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTranslucent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${pet.stage}단계',
                          style: AppText.of(
                            AppFontSize.label,
                            weight: W.heavy,
                            color: AppColors.primaryStrong,
                          ),
                        ),
                        const SizedBox(width: AppSpace.s10),
                        Text(
                          pet.stageName,
                          style: AppText.of(AppFontSize.label, weight: W.bold),
                        ),
                        const SizedBox(width: AppSpace.s10),
                        Expanded(child: ProgressBar(value: pet.stageProgress)),
                        const SizedBox(width: AppSpace.s10),
                        Text(
                          foodLeft == 0 ? '오늘 다 모았어요' : '먹이 $foodLeft개 더',
                          style: AppText.of(
                            AppFontSize.caption,
                            weight: W.bold,
                            color: AppColors.sub,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // 배부름
                Positioned(
                  left: 16,
                  bottom: 16,
                  height: 40,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s14,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTranslucent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '배부름',
                          style: AppText.of(
                            AppFontSize.caption,
                            weight: W.heavy,
                          ),
                        ),
                        const SizedBox(width: AppSpace.s8),
                        ProgressBar(
                          value: pet.fullness(now),
                          width: 72,
                          color: hunger == Hunger.hungry
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Text(
                          hoursAgo < 1 ? '방금 먹음' : '$hoursAgo시간 전에 먹음',
                          style: AppText.of(
                            AppFontSize.caption2,
                            weight: W.bold,
                            color: AppColors.sub,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // 말풍선
                Positioned(
                  left: mid + 57,
                  top: 128,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s12,
                      vertical: AppSpace.s8,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(AppRadius.bubble),
                        topRight: Radius.circular(AppRadius.bubble),
                        bottomRight: Radius.circular(AppRadius.bubble),
                        bottomLeft: Radius.circular(AppRadius.bubbleTail),
                      ),
                    ),
                    child: FlashText(
                      trigger: pet.fedToday,
                      normal: hunger.label,
                      flash: '냠냠, 맛있어요!',
                      style: AppText.of(AppFontSize.label, weight: W.bold),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ActionButtons extends ConsumerWidget {
  const _ActionButtons();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final food = ref.watch(walletProvider.select((w) => w.food));

    void feed() => feedPet(context, ref);

    Widget whiteButton(EmojiAsset emoji, String label) => Expanded(
      flex: 10,
      child: Pressable(
        onTap: () => showComingSoon(context),
        height: 96,
        radius: AppRadius.buttonLg,
        color: AppColors.surface,
        padding: const EdgeInsets.all(AppSpace.s8),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Emoji(emoji, size: 34),
              const SizedBox(height: AppSpace.s8),
              Text(
                label,
                style: AppText.of(AppFontSize.bodyLarge, weight: W.bold),
              ),
            ],
          ),
        ),
      ),
    );

    return Row(
      children: [
        Expanded(
          flex: 13,
          child: Pressable(
            onTap: feed,
            height: 96,
            radius: AppRadius.buttonLg,
            color: AppColors.primary,
            padding: const EdgeInsets.all(AppSpace.s8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppIcon(
                    AppIconData.bowl,
                    size: 30,
                    color: AppColors.onPrimary,
                  ),
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    '먹이 주기',
                    style: AppText.of(
                      AppFontSize.subtitle,
                      weight: W.heavy,
                      color: AppColors.onPrimary,
                    ),
                  ),
                  Text(
                    food == 0 ? '먹이 없음' : '$food개 남음',
                    style: AppText.of(
                      AppFontSize.caption2,
                      weight: W.bold,
                      color: AppColors.onPrimarySub,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpace.s10),
        whiteButton(EmojiAsset.personWalking, '걸음 보상'),
        const SizedBox(width: AppSpace.s10),
        whiteButton(EmojiAsset.tShirt, '꾸미기'),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s18,
        vertical: AppSpace.s16,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '다 키우면',
            style: AppText.of(
              AppFontSize.caption,
              weight: W.bold,
              color: AppColors.primaryStrong,
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            '제휴 간식 쿠폰',
            style: AppText.of(
              AppFontSize.subtitle,
              weight: W.heavy,
              lineHeight: 23,
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            '매일 오면 약 $days일 남았어요',
            style: AppText.of(AppFontSize.caption, color: AppColors.sub),
          ),
        ],
      ),
    );
  }
}

class _Missions extends ConsumerWidget {
  const _Missions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fedToday = ref.watch(petProvider.select((p) => p.fedToday));
    final steps = ref.watch(todayStepsProvider);
    final quizRight = ref.watch(
      quizProvider(QuizKind.daily).select((q) => q.rewarded),
    );
    final claimed = ref.watch(claimedMissionsProvider);

    final missions = [
      PetMission(
        id: 'feed-3',
        title: '먹이 3번 주기',
        current: math.min(fedToday, 3),
        goal: 3,
        rewardFood: 1,
      ),
      PetMission(
        id: 'steps-5000',
        title: '걸음 5,000보 걷기',
        current: math.min(steps, 5000),
        goal: 5000,
        rewardFood: 3,
        format: formatNumber,
      ),
      PetMission(
        id: 'quiz-1',
        title: '퀴즈 1개 맞히기',
        current: quizRight ? 1 : 0,
        goal: 1,
        rewardFood: 1,
      ),
    ];

    return Column(
      children: [
        for (final m in missions)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 숫자 길이가 달라도 진행 바가 모두 같은 길이가 되도록 숫자는 제목 줄에 둔다
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              m.title,
                              style: AppText.of(
                                AppFontSize.bodyLarge,
                                weight: W.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.s8),
                          Text(
                            '${m.format(m.current)}/${m.format(m.goal)}',
                            style: AppText.of(
                              AppFontSize.caption,
                              weight: W.bold,
                              color: AppColors.sub,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.s10),
                      ProgressBar(value: m.progress, height: 6),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s14),
                // 상태마다 폭·높이가 달라 진행 바 끝이 들쭉날쭉했다. 같은 크기 칸에 오른쪽 정렬로 둔다.
                SizedBox(
                  width: _missionTrailingWidth,
                  // 받기 버튼의 누르는 영역(48dp)까지 담아야 버튼이 줄어들지 않는다
                  height: kMinTapSize,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _trailing(context, ref, m, claimed),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _trailing(
    BuildContext context,
    WidgetRef ref,
    PetMission m,
    Set<String> claimed,
  ) {
    if (claimed.contains(m.id)) {
      return Text(
        '받았어요',
        style: AppText.of(
          AppFontSize.body,
          weight: W.bold,
          color: AppColors.sub,
        ),
      );
    }
    if (m.done) {
      return SmallPrimaryButton(
        label: '받기',
        height: 34,
        horizontalPadding: 12,
        onTap: () {
          ref.read(claimedMissionsProvider.notifier).claim(m.id, m.rewardFood);
          rewardHaptic();
          showToast(context, '먹이 ${m.rewardFood}개를 받았어요');
        },
      );
    }
    return Text(
      '먹이 +${m.rewardFood}',
      style: AppText.of(
        AppFontSize.subtitle,
        weight: W.heavy,
        color: AppColors.primary,
      ),
    );
  }
}

/// 미션 오른쪽 칸 폭. '받았어요'(15pt)가 들어가는 크기.
const double _missionTrailingWidth = 64;

class _DecorList extends StatelessWidget {
  const _DecorList();

  static const _items = [
    (
      emoji: EmojiAsset.billedCap,
      name: '오리 모자',
      tile: AppColors.primaryTint,
      price: '300P',
      owned: false,
    ),
    (
      emoji: EmojiAsset.scarf,
      name: '체크 스카프',
      tile: AppColors.tileBlue,
      price: '보유 중',
      owned: true,
    ),
    (
      emoji: EmojiAsset.teddyBear,
      name: '곰돌이 인형',
      tile: AppColors.tileLilac,
      price: '800P',
      owned: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in _items) ...[
            PlainTap(
              onTap: () => showComingSoon(context),
              child: SizedBox(
                width: 120,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EmojiTile(
                      emoji: item.emoji,
                      color: item.tile,
                      size: 120,
                      emojiSize: 72,
                      radius: AppRadius.card,
                    ),
                    const SizedBox(height: AppSpace.s8),
                    Text(
                      item.name,
                      style: AppText.of(AppFontSize.body, weight: W.semibold),
                    ),
                    Text(
                      item.price,
                      style: item.owned
                          ? AppText.of(
                              AppFontSize.label,
                              weight: W.bold,
                              color: AppColors.sub,
                            )
                          : AppText.of(AppFontSize.bodyLarge, weight: W.heavy),
                    ),
                  ],
                ),
              ),
            ),
            if (item != _items.last) const SizedBox(width: AppSpace.s12),
          ],
        ],
      ),
    );
  }
}
