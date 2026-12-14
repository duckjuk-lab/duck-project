import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../../rewards/application/reward_rules.dart';
import 'onboarding_widgets.dart';

/// 첫 먹이 주기 따라 하기 (3/3). 펫을 고른 바로 다음, 먹이 주기를 직접 한 번 해 본다.
/// 건너뛰기는 없고, 누르면 바로 반응이 와서 10초 안에 끝난다.
class FirstFeedScreen extends ConsumerStatefulWidget {
  const FirstFeedScreen({super.key});

  @override
  ConsumerState<FirstFeedScreen> createState() => _FirstFeedScreenState();
}

class _FirstFeedScreenState extends ConsumerState<FirstFeedScreen> {
  bool _fed = false;

  void _feed() {
    ref.read(petProvider.notifier).welcomeFeed();
    rewardHaptic();
    setState(() => _fed = true);
  }

  @override
  Widget build(BuildContext context) {
    final pet = ref.watch(petProvider);

    return FlowScaffold(
      header: const StepHeader(step: 3),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s32,
          AppSpace.s20,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnboardingTitle(
              title: '${pet.name}에게\n첫 먹이를 줘 볼까요?',
              description:
                  '먹이 ${formatNumber(petGrowFood)}개를 먹으면 다 자라고 기프티콘을 받아요',
            ),
            const SizedBox(height: AppSpace.s40),
            Center(
              child: Container(
                width: _artSize,
                height: _artSize,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: Bounce(
                  trigger: _fed,
                  child: Emoji(
                    pet.species.face,
                    size: _petEmojiSize,
                    semanticLabel: pet.name,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s20),
            // 먹이를 주면 펫이 고마워한다
            SizedBox(
              height: _bubbleHeight,
              child: _fed
                  ? PopIn(
                      child: Center(
                        child: Text(
                          keepAll('냠냠! 고마워요 ${pet.species.cry}'),
                          semanticsLabel: '냠냠! 고마워요',
                          style: AppText.of(
                            AppFontSize.title4,
                            weight: W.heavy,
                            color: AppColors.primaryStrong,
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        '아래 버튼을 눌러 먹이를 줘요',
                        style: AppText.of(
                          AppFontSize.body,
                          weight: W.bold,
                          color: AppColors.sub,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      // 처음엔 버튼이 몇 번 커졌다 작아지며 여기를 누르라고 알려 준다
      bottom: _fed
          ? PrimaryCta(
              label: '다음',
              onPressed: () => context.go(AppRoutes.firstPoint),
            )
          : Nudge(
              active: true,
              child: PrimaryCta(label: '먹이 주기', onPressed: _feed),
            ),
    );
  }
}

/// 펫 그림
const _artSize = 184.0;
const _petEmojiSize = 136.0;

/// 안내·반응 한 줄 자리 (바뀌어도 화면이 흔들리지 않게)
const _bubbleHeight = 36.0;
