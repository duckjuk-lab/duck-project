import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/onboarding.dart';
import '../application/real_pet.dart';
import 'onboarding_widgets.dart';

/// 반려동물 보호자인지 (시안 OnbGuardian, 1/4)
class GuardianScreen extends ConsumerStatefulWidget {
  const GuardianScreen({super.key});

  @override
  ConsumerState<GuardianScreen> createState() => _GuardianScreenState();
}

class _GuardianScreenState extends ConsumerState<GuardianScreen> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: ref.read(onboardingProvider).realPetName,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(onboardingProvider.select((s) => s.guardian));
    final controller = ref.read(onboardingProvider.notifier);

    return FlowScaffold(
      header: const StepHeader(step: 1),
      body: SingleChildScrollView(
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
              title: '지금 함께 사는\n반려동물이 있나요?',
              description: '알려주시면 맞춤 상품을 골라드려요',
            ),
            const SizedBox(height: AppSpace.s32),
            for (final g in Guardian.values) ...[
              Pressable(
                onTap: () => controller.selectGuardian(g),
                height: AppSize.listRow,
                radius: AppRadius.tile,
                color: g == selected ? AppColors.primaryTint : AppColors.bg,
                border: selectedBorder(g == selected),
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
                semanticLabel: g.label,
                selected: g == selected,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        g.label,
                        style: AppText.of(AppFontSize.subtitle, weight: W.bold),
                      ),
                    ),
                    if (g == selected)
                      const AppIcon(
                        AppIconData.check,
                        size: AppIconSize.md,
                        color: AppColors.primary,
                        strokeWidth: AppIconStroke.bold,
                      ),
                  ],
                ),
              ),
              if (g != Guardian.values.last)
                const SizedBox(height: AppSpace.s10),
            ],
            // 함께 사는 아이가 있으면 이름도 받는다 (선택, 기획서 3-1)
            if (selected != null && selected != Guardian.none) ...[
              const SizedBox(height: AppSpace.s24),
              Text(
                '우리 아이 이름 (선택)',
                style: AppText.of(AppFontSize.body, weight: W.bold),
              ),
              const SizedBox(height: AppSpace.s8),
              TextField(
                controller: _name,
                maxLength: realPetNameMax,
                onChanged: controller.setRealPetName,
                style: AppText.of(AppFontSize.body),
                decoration: InputDecoration(
                  hintText: '이름을 알려 주시면 그 아이 이야기로 골라 드려요',
                  hintStyle: AppText.of(AppFontSize.body, color: AppColors.sub),
                  filled: true,
                  fillColor: AppColors.bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.cardSm),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: '다음',
        onPressed: selected == null
            ? null
            : () => context.push(AppRoutes.petPick),
      ),
    );
  }
}
