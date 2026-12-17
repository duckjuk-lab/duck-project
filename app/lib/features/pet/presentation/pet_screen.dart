import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../rewards/application/attendance.dart';
import '../../rewards/application/wallet.dart';
import '../application/pet.dart';
import '../application/pet_lines.dart';
import 'pet_art.dart';
import 'feed_action.dart';
import 'pet_news.dart';
import '../../today/presentation/today_tasks_view.dart';
import '../application/affection.dart';
import '../../../app/router.dart';
import '../../my/application/our_pet.dart';
import '../application/decor.dart';
import '../application/steps.dart';

/// 펫 탭 (시안 Pet): 방, 먹이 주기, 오늘 미션, 꾸미기
class PetScreen extends ConsumerStatefulWidget {
  const PetScreen({super.key});

  @override
  ConsumerState<PetScreen> createState() => _PetScreenState();
}

class _PetScreenState extends ConsumerState<PetScreen> {
  /// `걸음 보상` 버튼을 누르면 이 제목까지 내려간다
  final _stepsKey = GlobalKey();

  void _showSteps() {
    final target = _stepsKey.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDuration.sheetIn,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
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
                            '내 펫의 방',
                            style: AppText.of(
                              AppFontSize.headline2,
                              weight: W.heavy,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.s12),
                        const PetNews(),
                        const SizedBox(height: AppSpace.s12),
                        const _MealRow(),
                        const SizedBox(height: AppSpace.s12),
                        const _Room(),
                        const SizedBox(height: AppSpace.s12),
                        const _AffectionRow(),
                        const SizedBox(height: AppSpace.s12),
                        _ActionButtons(onSteps: _showSteps),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.s16,
                      AppSpace.s24,
                      AppSpace.s16,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _GoalCard(pet: pet, now: ref.watch(clockProvider)()),
                        const SizedBox(height: AppSpace.s32),
                        Text(
                          '오늘 할 일',
                          style: AppText.of(
                            AppFontSize.title2,
                            weight: W.heavy,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s4),
                        const TodayTaskList(),
                        const SizedBox(height: AppSpace.s36),
                        // 걸음 수는 권한이 없는 사람도 있어 오늘 할 일과 따로 둔다
                        Text(
                          '걸음 보상',
                          key: _stepsKey,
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
                                '펫 꾸미기',
                                style: AppText.of(
                                  AppFontSize.title2,
                                  weight: W.heavy,
                                ),
                              ),
                            ),
                            PlainTap(
                              onTap: () => context.push(AppRoutes.decor),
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

/// 밥 시간 3칸 (아침·점심·저녁). 먹은 끼니는 채워지고 지금 끼니는 테두리.
class _MealRow extends ConsumerWidget {
  const _MealRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final meals = ref.watch(petProvider.select((p) => p.mealsToday));
    final current = Meal.at(now);
    return Row(
      children: [
        for (final m in Meal.values) ...[
          Expanded(
            child: Semantics(
              label:
                  '${m.label}밥 ${meals.contains(m)
                      ? '먹었어요'
                      : m == current
                      ? '지금 밥 시간'
                      : '아직'}',
              excludeSemantics: true,
              child: Container(
                height: _mealChipHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: meals.contains(m)
                      ? AppColors.primaryTint
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                  border: Border.all(
                    color: m == current && !meals.contains(m)
                        ? AppColors.primary
                        : AppColors.line,
                    width: m == current ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: _mealDotSize,
                      height: _mealDotSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: meals.contains(m)
                            ? AppColors.primary
                            : AppColors.line,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s6),
                    Text(
                      m.label,
                      style: AppText.of(
                        AppFontSize.label,
                        weight: W.bold,
                        color: meals.contains(m) || m == current
                            ? AppColors.primaryStrong
                            : AppColors.sub,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (m != Meal.values.last) const SizedBox(width: AppSpace.s8),
        ],
      ],
    );
  }
}

/// 펫 방. 펫을 누르면 쓰다듬기 반응을 한다 (기획서 P0-5, 보상 없음).
class _Room extends ConsumerStatefulWidget {
  const _Room();

  @override
  ConsumerState<_Room> createState() => _RoomState();
}

class _RoomState extends ConsumerState<_Room> {
  /// 반응할 때마다 바뀐다 (통통 튀기·말풍선)
  int _reaction = 0;

  /// 쓰다듬을 때마다 바뀐다 (하트가 떠오름)
  int _hearts = 0;
  String _flash = _fedLine;
  int _touches = 0;
  DateTime? _lastTouch;
  bool _tickled = false;
  final _random = math.Random();

  void _react(String line) => setState(() {
    _flash = line;
    _reaction++;
  });

  void _touch() {
    final now = ref.read(clockProvider)();
    final last = _lastTouch;
    // 연달아 눌러도 2초에 한 번만 반응한다
    if (last != null && now.difference(last) < _touchGap) return;
    _lastTouch = now;
    _touches++;
    if (_touches > _tickleAfter && !_tickled) {
      _tickled = true;
      _react(petTickledLine);
      return;
    }
    final pet = ref.read(petProvider);
    final lines = petTouchLines[pet.hunger(now)]!;
    _hearts++;
    _react(lines[_random.nextInt(lines.length)]);
  }

  @override
  Widget build(BuildContext context) {
    // 먹이를 먹으면 냠냠 반응
    ref.listen(petProvider, (prev, next) {
      if (prev == null || prev.fedToday == next.fedToday) return;
      // 오래 쉬다 와서 먹이를 주면 반가워한다 (배고픔은 벌이 아니다)
      final waited = prev.hunger(ref.read(clockProvider)()) == Hunger.waiting;
      final now = ref.read(clockProvider)();
      // 밥 시간에 처음 먹으면 끼니 대사, 놓친 끼니 뒤 처음이면 기다렸다는 말
      final meal = next.mealsToday.difference(prev.mealsToday);
      final missed = missedMealOnFeed(prev, now);
      _react(
        waited
            ? petReunionLine
            : meal.isNotEmpty
            ? mealFedLine(meal.first, now)
            : missed != null
            ? mealMissedLines[missed]!
            : _fedLine,
      );
    });
    final pet = ref.watch(petProvider);
    final now = ref.watch(clockProvider)();
    final hunger = pet.hunger(now);
    final hoursAgo = now.difference(pet.lastFedAt).inHours;
    final foodLeft = pet.foodToNextStage;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.cardLg),
      child: SizedBox(
        height: _roomHeight,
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
                  height: _floorHeight,
                  child: ColoredBox(color: AppColors.roomFloor),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: _floorHeight,
                  height: _floorEdgeHeight,
                  child: ColoredBox(color: AppColors.roomFloorEdge),
                ),
                const Positioned(
                  left: _windowLeft,
                  top: _windowTop,
                  child: Emoji(EmojiAsset.window, size: _windowEmojiSize),
                ),
                const Positioned(
                  right: _frameRight,
                  top: _windowTop,
                  child: _OurPetFrame(),
                ),
                const Positioned(
                  left: _roomItemLeft,
                  bottom: _roomItemBottom,
                  child: _RoomItem(),
                ),
                const Positioned(
                  right: _plantRight,
                  bottom: _plantBottom,
                  child: Emoji(EmojiAsset.pottedPlant, size: _plantEmojiSize),
                ),
                Positioned(
                  left: mid - 110,
                  bottom: _rugBottom,
                  width: _rugWidth,
                  height: _rugHeight,
                  child: const DecoratedBox(
                    decoration: ShapeDecoration(
                      color: AppColors.roomRug,
                      shape: OvalBorder(),
                    ),
                  ),
                ),
                Positioned(
                  left: mid - 88,
                  bottom: _petBottom,
                  child: Semantics(
                    button: true,
                    label: '${pet.name} 쓰다듬기',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: _touch,
                      child: Bounce(
                        trigger: _reaction,
                        child: _Dressed(
                          species: pet.species,
                          child: PetArt(pet, size: _petEmojiSize, body: true),
                        ),
                      ),
                    ),
                  ),
                ),
                // 쓰다듬으면 하트가 떠오른다
                Positioned(
                  left: mid - _heartSize / 2,
                  bottom: _petBottom + _petEmojiSize - _heartSize,
                  child: IgnorePointer(
                    child: FloatUp(
                      trigger: _hearts,
                      child: const AppIcon(
                        AppIconData.heart,
                        size: _heartSize,
                        color: AppColors.danger,
                        filled: true,
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  right: _bowlRight,
                  bottom: _bowlBottom,
                  child: Emoji(
                    EmojiAsset.bowlWithSpoon,
                    size: _bowlEmojiSize,
                    semanticLabel: '밥그릇',
                  ),
                ),
                // 성장 단계
                Positioned(
                  left: AppSpace.s16,
                  right: AppSpace.s16,
                  top: AppSpace.s16,
                  height: _stageBarHeight,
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
                          pet.grown ? '다 자랐어요' : '${formatNumber(foodLeft)}개 더',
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
                  left: AppSpace.s16,
                  bottom: AppSpace.s16,
                  height: _fullnessHeight,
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
                          width: _fullnessBarWidth,
                          color: hunger == Hunger.hungry
                              ? AppColors.danger
                              : AppColors.primary,
                        ),
                        const SizedBox(width: AppSpace.s8),
                        Text(
                          pet.neverFed
                              ? '아직 안 먹었어요'
                              : hoursAgo < 1
                              ? '방금 먹음'
                              : '$hoursAgo시간 전에 먹음',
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
                // 말풍선 (반응 대사는 두 줄까지 넘어갈 수 있게 오른쪽 끝을 막는다)
                Positioned(
                  left: mid + 57,
                  right: AppSpace.s8,
                  top: _bubbleTop,
                  child: Align(
                    alignment: Alignment.centerLeft,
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
                        trigger: _reaction,
                        normal: hunger.label,
                        flash: _flash,
                        style: AppText.of(AppFontSize.label, weight: W.bold),
                      ),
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

/// 애정도: 먹이 성장(주황 막대)과 구분되는 분홍 하트 5칸 + 레벨 칭호 + 놀아주기
class _AffectionRow extends ConsumerWidget {
  const _AffectionRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(affectionProvider);
    final now = ref.watch(clockProvider)();
    final name = ref.watch(petProvider.select((p) => p.name));
    final left = a.playsLeft(now);
    // 다음 레벨까지를 하트 5칸으로
    final filled = (a.progress * _hearts).floor().clamp(0, _hearts);

    void play() {
      final up = ref.read(affectionProvider.notifier).play();
      if (up == null) return;
      final s = ref.read(affectionProvider);
      showToast(
        context,
        up ? '$name와 ${s.title} 사이가 됐어요' : '$name가 좋아해요 · 애정도 +1',
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s16,
        AppSpace.s10,
        AppSpace.s10,
        AppSpace.s10,
      ),
      decoration: BoxDecoration(
        color: AppColors.affectionTint,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label:
                  '애정도 ${a.level}레벨 ${a.title}, '
                  '${a.maxLevel ? '최고 레벨' : '다음 레벨까지 ${a.toNext}'}',
              excludeSemantics: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '애정도 Lv.${a.level} ${a.title}',
                    style: AppText.of(AppFontSize.label, weight: W.heavy),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Row(
                    children: [
                      for (var i = 0; i < _hearts; i++) ...[
                        AppIcon(
                          AppIconData.heart,
                          size: AppIconSize.md,
                          color: AppColors.affection,
                          filled: i < filled,
                        ),
                        if (i < _hearts - 1) const SizedBox(width: AppSpace.s2),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          SmallPrimaryButton(
            label: left > 0 ? '놀아주기 $left/$affectionDailyPlays' : '내일 또 놀아요',
            onTap: left > 0
                ? play
                : () => showToast(context, '오늘은 충분히 놀았어요. 내일 또 놀아요'),
          ),
        ],
      ),
    );
  }
}

/// 애정도 하트 칸 수
const _hearts = 5;

class _ActionButtons extends ConsumerWidget {
  const _ActionButtons({required this.onSteps});

  /// 걸음 보상 칸으로 내려간다
  final VoidCallback onSteps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final food = ref.watch(walletProvider.select((w) => w.food));
    final now = ref.watch(clockProvider)();
    // 배고픈데 먹이가 있으면 먹이 주기 버튼이 몇 번 깜빡인다
    final hungry = ref.watch(
      petProvider.select((p) => p.hunger(now) == Hunger.hungry),
    );

    void feed() => feedPet(context, ref);

    Widget whiteButton(EmojiAsset emoji, String label, {VoidCallback? onTap}) =>
        Expanded(
          flex: 10,
          child: Pressable(
            onTap: onTap,
            height: _actionHeight,
            radius: AppRadius.buttonLg,
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpace.s8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Emoji(emoji, size: _actionEmojiSize),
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
          child: Nudge(
            active: hungry && food > 0,
            child: FeedHold(
              child: Pressable(
                onTap: feed,
                height: _actionHeight,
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
                        size: AppIconSize.xxl,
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
          ),
        ),
        const SizedBox(width: AppSpace.s10),
        whiteButton(EmojiAsset.personWalking, '걸음 보상', onTap: onSteps),
        const SizedBox(width: AppSpace.s10),
        whiteButton(
          EmojiAsset.tShirt,
          '꾸미기',
          onTap: () => context.push(AppRoutes.decor),
        ),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.pet, required this.now});

  final PetState pet;
  final DateTime now;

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
            pet.grown ? '다 키웠어요' : '다 키우면',
            style: AppText.of(
              AppFontSize.caption,
              weight: W.bold,
              color: AppColors.primaryStrong,
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            '${formatNumber(petGiftWon)}원 기프티콘',
            style: AppText.of(
              AppFontSize.subtitle,
              weight: W.heavy,
              leading: AppLeading.tight,
            ),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            pet.grown
                ? '기프티콘함으로 보내 드렸어요'
                : '먹이 ${formatNumber(pet.foodToGrow)}개 더, 매일 오면 약 ${pet.daysToFullyGrown}일',
            style: AppText.of(AppFontSize.caption, color: AppColors.sub),
          ),
          if (pet.grown) ...[
            const SizedBox(height: AppSpace.s12),
            SmallPrimaryButton(
              label: '다음 친구 데려오기',
              onTap: () => context.push(AppRoutes.nextPet),
            ),
          ],
          const SizedBox(height: AppSpace.s12),
          // 오늘 먹인 양 / 어제보다 (확정안 3-2)
          Container(
            padding: const EdgeInsets.only(top: AppSpace.s12),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.primarySoft)),
            ),
            child: Row(
              children: [
                Text(
                  '오늘 먹인 양',
                  style: AppText.of(AppFontSize.caption, weight: W.bold),
                ),
                const SizedBox(width: AppSpace.s6),
                Text(
                  '${formatNumber(pet.fedOn(now))}개',
                  style: AppText.of(
                    AppFontSize.subtitle,
                    weight: W.heavy,
                    color: AppColors.primaryStrong,
                  ),
                ),
                const Spacer(),
                Text(
                  fedCompareLabel(pet.fedOn(now), pet.fedDayBeforeOn(now)),
                  style: AppText.of(AppFontSize.caption, color: AppColors.sub),
                ),
              ],
            ),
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
    final steps = ref.watch(todayStepsProvider);
    final claimed = ref.watch(claimedMissionsProvider);

    final missions = [
      PetMission(
        id: 'steps-$stepGoal',
        title: '걸음 ${formatNumber(stepGoal)}보 걷기',
        current: math.min(steps, stepGoal),
        goal: stepGoal,
        rewardFood: stepFood,
        format: formatNumber,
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
                      ProgressBar(value: m.progress, height: _missionBarHeight),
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
    if (!m.done && ref.watch(stepsProvider.select((s) => s.canConnect))) {
      // 걸음 기록을 읽으려면 헬스 커넥트 허락이 필요하다
      return SmallPrimaryButton(
        label: '걸음 연결',
        height: _claimButtonHeight,
        horizontalPadding: 12,
        onTap: () => ref.read(stepsProvider.notifier).connect(),
      );
    }
    if (m.done) {
      return SmallPrimaryButton(
        label: '받기',
        height: _claimButtonHeight,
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

/// 먹이를 먹었을 때 말풍선
const _fedLine = '냠냠, 맛있어요!';

/// 쓰다듬기: 이 간격 안에 다시 누르면 반응하지 않는다
const _touchGap = Duration(seconds: 2);

/// 이만큼 넘게 쓰다듬으면 "간지러워요!" 한 번
const _tickleAfter = 10;

/// 미션 오른쪽 칸 폭. '받았어요'(15pt)가 들어가는 크기.
const double _missionTrailingWidth = 64;

/// 펫 탭 꾸미기 줄: 아이템을 옆으로 넘겨 보고, 누르면 상점
class _DecorList extends ConsumerWidget {
  const _DecorList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decor = ref.watch(decorProvider);
    // 걸친 것 → 가진 것 → 안 가진 것
    int rank(DecorItem i) => decor.isEquipped(i)
        ? 0
        : decor.owned.contains(i)
        ? 1
        : 2;
    final items = [...DecorItem.values]
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in items) ...[
            PlainTap(
              onTap: () => context.push(AppRoutes.decor),
              child: SizedBox(
                width: _itemTileSize,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EmojiTile(
                      emoji: item.emoji,
                      color: item.tile,
                      size: _itemTileSize,
                      emojiSize: 72,
                      radius: AppRadius.card,
                    ),
                    const SizedBox(height: AppSpace.s8),
                    Text(
                      item.title,
                      style: AppText.of(AppFontSize.body, weight: W.semibold),
                    ),
                    Text(
                      decor.isEquipped(item)
                          ? '걸치고 있어요'
                          : decor.owned.contains(item)
                          ? '가지고 있어요'
                          : '조각 ${item.price}개',
                      style: decor.owned.contains(item)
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
            if (item != items.last) const SizedBox(width: AppSpace.s12),
          ],
        ],
      ),
    );
  }
}

/// 걸친 머리·옷 아이템을 펫 그림 위에 얹는다.
/// 종마다 머리·몸 자리가 달라(강아지는 옆모습) 자리를 따로 둔다. 그림이 생기면 그림에 맞춰 바꾼다.
class _Dressed extends ConsumerWidget {
  const _Dressed({required this.species, required this.child});

  final PetSpecies species;
  final Widget child;

  static const _head = {
    PetSpecies.dog: Alignment(-0.5, -0.55),
    PetSpecies.cat: Alignment(0, -1),
    PetSpecies.duck: Alignment(-0.25, -1),
  };
  static const _body = {
    PetSpecies.dog: Alignment(-0.3, -0.05),
    PetSpecies.cat: Alignment(0, 1.1),
    PetSpecies.duck: Alignment(-0.3, 0.1),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(decorProvider.select((d) => d.equipped));
    final head = on[DecorSlot.head];
    final outfit = on[DecorSlot.outfit];
    if (head == null && outfit == null) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        if (outfit != null)
          Positioned.fill(
            child: Align(
              alignment: _body[species]!,
              child: Emoji(
                outfit.emoji,
                size: _outfitSize,
                semanticLabel: outfit.title,
              ),
            ),
          ),
        if (head != null)
          Positioned.fill(
            child: Align(
              alignment: _head[species]!,
              child: Transform.translate(
                offset: const Offset(0, -_hatLift),
                child: Emoji(
                  head.emoji,
                  size: _hatSize,
                  semanticLabel: head.title,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 방에 둔 아이템 (왼쪽 바닥)
class _RoomItem extends ConsumerWidget {
  const _RoomItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = ref.watch(
      decorProvider.select((d) => d.equipped[DecorSlot.room]),
    );
    if (item == null) return const SizedBox.shrink();
    return Emoji(item.emoji, size: _roomItemSize, semanticLabel: item.title);
  }
}

/// 꾸미기 아이템 크기·자리 (펫 그림 176 기준)
const _hatSize = 64.0;
const _hatLift = 22.0;
const _outfitSize = 56.0;
const _roomItemSize = 60.0;
const _roomItemLeft = 20.0;
const _roomItemBottom = 84.0;

/// 펫 방 그림 (위치는 방 크기 기준)
const _roomHeight = 360.0;
const _floorHeight = 128.0;
const _floorEdgeHeight = 6.0;
const _windowLeft = 24.0;
const _windowTop = 72.0;
const _windowEmojiSize = 100.0;
const _plantRight = 22.0;
const _plantBottom = 112.0;

/// 우리 아이 액자 (방 오른쪽 벽)
const _frameRight = 28.0;
const _frameSize = 64.0;
const _frameBorder = 5.0;
const _plantEmojiSize = 78.0;
const _rugBottom = 40.0;
const _rugWidth = 220.0;
const _rugHeight = 44.0;
const _petBottom = 46.0;
const _petEmojiSize = 176.0;

/// 쓰다듬기 하트
const _heartSize = 36.0;
const _bowlRight = 26.0;
const _bowlBottom = 22.0;
const _bowlEmojiSize = 56.0;
const _bubbleTop = 128.0;

/// 방 위 성장 단계·배부름 표시
const _stageBarHeight = 44.0;
const _fullnessHeight = 40.0;
const _fullnessBarWidth = 72.0;

/// 아래 큰 버튼 (AppRadius.buttonLg)
const _actionHeight = 96.0;
const _actionEmojiSize = 34.0;

/// 미션 진행 바·받기 버튼
const _missionBarHeight = 6.0;
const _claimButtonHeight = 34.0;

/// 아이템 타일
const _itemTileSize = 120.0;

/// 밥 시간 칸
const _mealChipHeight = 36.0;
const _mealDotSize = 8.0;

/// 우리 아이 액자 (기획서 3-2): 실제 반려동물 사진을 고르면 방 벽에 걸린다. 누르면 우리 아이 화면.
class _OurPetFrame extends ConsumerWidget {
  const _OurPetFrame();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(ourPetProvider).photoPath;
    if (path == null || !File(path).existsSync()) {
      return const SizedBox.shrink();
    }
    return Semantics(
      button: true,
      label: '우리 아이 액자',
      child: GestureDetector(
        onTap: () => context.push(AppRoutes.ourPet),
        child: Transform.rotate(
          angle: -0.05,
          child: Container(
            width: _frameSize,
            height: _frameSize,
            padding: const EdgeInsets.all(_frameBorder),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.chip),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.chip),
              child: Image.file(File(path), fit: BoxFit.cover),
            ),
          ),
        ),
      ),
    );
  }
}
