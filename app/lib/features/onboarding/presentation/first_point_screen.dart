import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/session/session.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../application/onboarding.dart';
import '../../rewards/application/attendance.dart';

/// 첫 출석 보상 (시안 OnbFirstPoint, 4/4)
class FirstPointScreen extends ConsumerStatefulWidget {
  const FirstPointScreen({super.key});

  @override
  ConsumerState<FirstPointScreen> createState() => _FirstPointScreenState();
}

class _FirstPointScreenState extends ConsumerState<FirstPointScreen> {
  /// 약관 동의를 저장하는 동안 버튼을 막는다
  bool _saving = false;

  Future<void> _start() async {
    setState(() => _saving = true);
    try {
      // 약관 동의를 서버에 남겨야 온보딩을 마친 회원이 된다
      await ref.read(onboardingProvider.notifier).saveConsents();
    } catch (e, st) {
      debugPrint('[onboarding] 약관 동의 저장 실패: $e\n$st');
      if (mounted) {
        setState(() => _saving = false);
        showToast(context, '저장하지 못했어요. 잠시 뒤 다시 눌러 주세요');
      }
      return;
    }
    if (!mounted) return;
    // 온보딩을 마친 기록을 남기면 다시는 온보딩을 보여 주지 않는다
    ref.read(sessionProvider.notifier).finishOnboarding();
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);

    return FlowScaffold(
      header: const SizedBox(height: _headerHeight),
      body: Column(
        children: [
          Container(
            width: _artWidth,
            height: _artHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppRadius.artLg),
            ),
            child: Emoji(
              pet.species.face,
              size: _petEmojiSize,
              semanticLabel: pet.name,
            ),
          ),
          const SizedBox(height: AppSpace.s28),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.rotate(
                angle: -10 * math.pi / 180,
                child: const DuckFootStamp(size: _stampSize),
              ),
              const SizedBox(width: AppSpace.s6),
              Text(
                '첫 출석 완료',
                style: AppText.of(
                  AppFontSize.bodyLarge,
                  weight: W.bold,
                  color: AppColors.primaryStrong,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s10),
          Text(
            '${josa(pet.name, '를', '을')} 만났어요\n${attendancePoints}P를 드릴게요',
            textAlign: TextAlign.center,
            style: AppText.of(
              AppFontSize.display2,
              weight: W.heavy,
              leading: AppLeading.tight,
            ),
          ),
          const SizedBox(height: AppSpace.s10),
          Text(
            '내일도 오면 먹이 $attendanceFood개와 ${attendancePoints}P를 또 받아요',
            style: AppText.of(AppFontSize.bodyLarge, color: AppColors.sub),
          ),
          const SizedBox(height: AppSpace.s28),
          const MascotBubble(
            message: '매일 같이 키워요, 꽥!',
            bubbleColor: AppColors.bg,
          ),
        ],
      ),
      bottom: PrimaryCta(label: '시작하기', onPressed: _saving ? null : _start),
    );
  }
}

/// 헤더 자리 높이 (뒤로 가기 없는 화면)
const _headerHeight = 72.0;

/// 펫 그림 자리
const _artWidth = 200.0;
const _artHeight = 176.0;
const _petEmojiSize = 168.0;

/// 발도장
const _stampSize = 22.0;
