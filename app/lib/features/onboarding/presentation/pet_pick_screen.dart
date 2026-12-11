import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../pet/application/pet.dart';
import '../../rewards/application/reward_rules.dart';
import '../application/onboarding.dart';
import 'onboarding_widgets.dart';

/// 함께 키울 펫 고르기 (시안 OnbPetPick, 2/4)
class PetPickScreen extends ConsumerWidget {
  const PetPickScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected =
        ref.watch(onboardingProvider.select((s) => s.species)) ??
        PetSpecies.dog;
    final controller = ref.read(onboardingProvider.notifier);

    return FlowScaffold(
      header: const StepHeader(step: 2),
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
            const OnboardingTitle(
              title: '덕분에에서 함께 키울\n친구를 골라주세요',
              description: '매일 오면 $_daysToGrow일쯤 다 자라요',
            ),
            const SizedBox(height: AppSpace.s32),
            Row(
              children: [
                for (final s in PetSpecies.values) ...[
                  Expanded(
                    child: Pressable(
                      onTap: () => controller.selectSpecies(s),
                      radius: AppRadius.card,
                      color: s == selected
                          ? AppColors.primaryTint
                          : AppColors.bg,
                      border: selectedBorder(s == selected),
                      padding: const EdgeInsets.fromLTRB(
                        0,
                        AppSpace.s18,
                        0,
                        AppSpace.s14,
                      ),
                      semanticLabel: s.label,
                      selected: s == selected,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Center(
                            child: Column(
                              children: [
                                Emoji(s.face, size: _faceEmojiSize),
                                const SizedBox(height: AppSpace.s6),
                                Text(
                                  s.label,
                                  style: AppText.of(
                                    AppFontSize.bodyLarge,
                                    weight: W.heavy,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (s == selected)
                            Positioned(
                              right: AppSpace.s10,
                              top: -8,
                              child: Container(
                                width: AppSize.check,
                                height: AppSize.check,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const AppIcon(
                                  AppIconData.check,
                                  size: AppIconSize.xs,
                                  color: AppColors.onPrimary,
                                  strokeWidth: AppIconStroke.heavy,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (s != PetSpecies.values.last)
                    const SizedBox(width: AppSpace.s10),
                ],
              ],
            ),
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: '다음',
        onPressed: () {
          controller
            ..selectSpecies(selected)
            ..finish();
          context.go(AppRoutes.firstPoint);
        },
      ),
    );
  }
}

/// 펫 얼굴
const _faceEmojiSize = 85.0;

/// 처음부터 다 키울 때까지 걸리는 날 (매일 미션을 다 하는 기준)
const _daysToGrow = (petGrowFood + expectedDailyFood - 1) ~/ expectedDailyFood;
