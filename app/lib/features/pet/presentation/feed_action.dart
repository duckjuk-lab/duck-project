import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../rewards/presentation/attend_flow.dart';
import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../quiz/application/quiz.dart';
import '../../rewards/application/attendance.dart';
import '../application/pet.dart';

/// 먹이 1개 주기. 주었으면 true, 먹이가 없으면 모으는 방법을 보여주고 false.
/// 이번 먹이로 다 자랐으면 축하 화면으로 가고 false (부른 쪽은 화면을 옮기지 않는다).
/// 이번 먹이로 성장 단계가 올랐으면 단계 업 화면을 띄운다 (화면은 그대로 두고 위에 연다).
bool feedPet(BuildContext context, WidgetRef ref) {
  final before = ref.read(petProvider);
  if (ref.read(petProvider.notifier).feed()) {
    rewardHaptic();
    final after = ref.read(petProvider);
    if (!before.grown && after.grown) {
      context
        ..go(AppRoutes.pet)
        ..push(AppRoutes.petGrown);
      return false;
    }
    if (after.stage > before.stage) {
      context.push(AppRoutes.petStageUp);
    }
    return true;
  }
  showNoFoodSheet(context, ref);
  return false;
}

/// 먹이 주기 버튼: 한 번 누르면 1개, 길게 누르면 손을 뗄 때까지 연속으로 (확정안 #9).
/// 먹이가 떨어지거나, 다 자라거나, 단계가 오르면 멈춘다.
class FeedHold extends ConsumerStatefulWidget {
  const FeedHold({super.key, required this.child});

  /// 한 번 누르기를 맡는 버튼 (보통 onTap 이 [feedPet] 인 Pressable)
  final Widget child;

  @override
  ConsumerState<FeedHold> createState() => _FeedHoldState();
}

class _FeedHoldState extends ConsumerState<FeedHold> {
  Timer? _timer;

  /// 1개 주고 계속 줘도 되면 true
  bool _feedOnce() {
    final stage = ref.read(petProvider).stage;
    final fed = feedPet(context, ref);
    return fed && ref.read(petProvider).stage == stage;
  }

  void _start() {
    _stop();
    if (!_feedOnce()) return;
    _timer = Timer.periodic(AppDuration.feedHold, (_) {
      // 다른 화면(상자 도착 등)이 위로 뜨면 멈춘다
      final covered = mounted && !(ModalRoute.of(context)?.isCurrent ?? true);
      if (!mounted || covered || !_feedOnce()) _stop();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 화면 낭독기는 안쪽 버튼(한 번에 1개)만 읽는다
    return GestureDetector(
      excludeFromSemantics: true,
      onLongPressStart: (_) => _start(),
      onLongPressEnd: (_) => _stop(),
      onLongPressCancel: _stop,
      child: widget.child,
    );
  }
}

void showNoFoodSheet(BuildContext context, WidgetRef ref) {
  final attended = ref.read(attendanceProvider).attendedToday;
  final quizDone = ref.read(quizProvider(QuizKind.daily)).selected != null;

  showAppSheet<void>(
    context,
    builder: (sheet) {
      void go(void Function() action) {
        Navigator.of(sheet).pop();
        action();
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: EmojiCircle(
              emoji: EmojiAsset.bowlWithSpoon,
              color: AppColors.bg,
              size: _bowlArtSize,
              emojiSize: 52,
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          Text(
            '먹이가 다 떨어졌어요',
            textAlign: TextAlign.center,
            style: AppText.of(AppFontSize.title3, weight: W.heavy),
          ),
          const SizedBox(height: AppSpace.s6),
          Text(
            attended && quizDone
                ? '내일 출석하면 먹이 $attendanceFood개를 받아요'
                : '출석, 퀴즈로 먹이를 모을 수 있어요',
            textAlign: TextAlign.center,
            style: AppText.of(AppFontSize.body, color: AppColors.sub),
          ),
          const SizedBox(height: AppSpace.s20),
          if (!attended)
            _Shortcut(
              emoji: EmojiAsset.spiralCalendar,
              tile: AppColors.primaryTint,
              title: '출석체크',
              sub: '먹이 $attendanceFood개',
              onTap: () => go(() => startAttendance(context, ref)),
            ),
          if (!quizDone)
            _Shortcut(
              emoji: EmojiAsset.redQuestionMark,
              tile: AppColors.tileYellow,
              title: '오늘의 퀴즈',
              sub: '맞히면 먹이 $quizFood개 + 포인트',
              onTap: () =>
                  go(() => context.push(AppRoutes.quiz(QuizKind.daily))),
            ),
        ],
      );
    },
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.emoji,
    required this.tile,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  final EmojiAsset emoji;
  final Color tile;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s8),
      child: Pressable(
        onTap: onTap,
        color: AppColors.bg,
        radius: AppRadius.tile,
        padding: const EdgeInsets.all(AppSpace.s14),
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
            const Icon(Icons.chevron_right_rounded, color: AppColors.chevron),
          ],
        ),
      ),
    );
  }
}

/// 먹이 그릇 그림
const _bowlArtSize = 80.0;
