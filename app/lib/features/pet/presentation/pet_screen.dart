import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../quiz/application/quiz.dart';
import '../../rewards/application/attendance.dart';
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
                            '내 펫의 방',
                            style: AppText.of(
                              AppFontSize.headline2,
                              weight: W.heavy,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.s12),
                        const _PetNews(),
                        const SizedBox(height: AppSpace.s12),
                        const _Room(),
                        const SizedBox(height: AppSpace.s12),
                        const _ActionButtons(),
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
                        _GoalCard(pet: pet),
                        const SizedBox(height: AppSpace.s32),
                        Text(
                          '오늘의 미션',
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

/// 오늘의 펫 소식: 펫이 먼저 거는 한 줄 (기획서 P0-4). 더기 말풍선(안내)과 달리 감정을 말한다.
class _PetNews extends ConsumerWidget {
  const _PetNews();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pet = ref.watch(petProvider);
    final streak = ref.watch(attendanceProvider.select((a) => a.streak));
    final now = ref.watch(clockProvider)();
    final line = petNewsLine(pet, streak: streak, now: now);
    return Semantics(
      label: '${pet.name}의 오늘 소식: $line',
      excludeSemantics: true,
      child: Row(
        children: [
          Emoji(pet.species.face, size: _newsFaceSize),
          const SizedBox(width: AppSpace.s8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s14,
                vertical: AppSpace.s10,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppRadius.bubbleTail),
                  topRight: Radius.circular(AppRadius.bubble),
                  bottomRight: Radius.circular(AppRadius.bubble),
                  bottomLeft: Radius.circular(AppRadius.bubble),
                ),
              ),
              child: Text(
                keepAll(line),
                style: AppText.of(AppFontSize.body, weight: W.bold),
              ),
            ),
          ),
        ],
      ),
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
    _react(lines[_random.nextInt(lines.length)]);
  }

  @override
  Widget build(BuildContext context) {
    // 먹이를 먹으면 냠냠 반응
    ref.listen(petProvider, (prev, next) {
      if (prev == null || prev.fedToday == next.fedToday) return;
      // 오래 쉬다 와서 먹이를 주면 반가워한다 (배고픔은 벌이 아니다)
      final waited = prev.hunger(ref.read(clockProvider)()) == Hunger.waiting;
      _react(waited ? petReunionLine : _fedLine);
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
                        child: Emoji(pet.species.body, size: _petEmojiSize),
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
        const SizedBox(width: AppSpace.s10),
        whiteButton(EmojiAsset.personWalking, '걸음 보상'),
        const SizedBox(width: AppSpace.s10),
        whiteButton(EmojiAsset.tShirt, '꾸미기'),
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.pet});

  final PetState pet;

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
        id: 'steps-$stepGoal',
        title: '걸음 ${formatNumber(stepGoal)}보 걷기',
        current: math.min(steps, stepGoal),
        goal: stepGoal,
        rewardFood: stepFood,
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

/// 펫 소식 앞 얼굴
const _newsFaceSize = 32.0;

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
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in _items) ...[
            PlainTap(
              onTap: () => showComingSoon(context),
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

/// 펫 방 그림 (위치는 방 크기 기준)
const _roomHeight = 360.0;
const _floorHeight = 128.0;
const _floorEdgeHeight = 6.0;
const _windowLeft = 24.0;
const _windowTop = 72.0;
const _windowEmojiSize = 100.0;
const _plantRight = 22.0;
const _plantBottom = 112.0;
const _plantEmojiSize = 78.0;
const _rugBottom = 40.0;
const _rugWidth = 220.0;
const _rugHeight = 44.0;
const _petBottom = 46.0;
const _petEmojiSize = 176.0;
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
