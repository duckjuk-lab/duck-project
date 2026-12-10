import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../pet/application/pet.dart';
import '../application/onboarding.dart';
import 'onboarding_widgets.dart';

/// 펫 이름 짓기 (시안 OnbName, 3/4)
class PetNameScreen extends ConsumerStatefulWidget {
  const PetNameScreen({super.key});

  @override
  ConsumerState<PetNameScreen> createState() => _PetNameScreenState();
}

class _PetNameScreenState extends ConsumerState<PetNameScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(onboardingProvider).name,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingProvider);
    final species = state.species ?? PetSpecies.dog;
    final name = state.name.trim();

    void submit() {
      if (name.isEmpty) return;
      ref.read(onboardingProvider.notifier).finish();
      context.go(AppRoutes.firstPoint);
    }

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
            OnboardingTitle(title: '${species.label} 이름을 지어주세요'),
            const SizedBox(height: AppSpace.s28),
            Center(
              child: Container(
                width: 180,
                height: 160,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.art),
                ),
                child: Emoji(species.face, size: 150),
              ),
            ),
            const SizedBox(height: AppSpace.s28),
            Text(
              '이름',
              style: AppText.of(
                AppFontSize.label,
                weight: W.bold,
                color: AppColors.sub,
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            TextField(
              controller: _controller,
              onChanged: ref.read(onboardingProvider.notifier).setName,
              onSubmitted: (_) => submit(),
              textInputAction: TextInputAction.done,
              inputFormatters: [
                LengthLimitingTextInputFormatter(petNameMaxLength),
              ],
              style: AppText.of(AppFontSize.title4, weight: W.bold),
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s16,
                  vertical: _fieldPadY,
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: AppSpace.s12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (state.name.isNotEmpty)
                        IconButton(
                          tooltip: '지우기',
                          onPressed: () {
                            _controller.clear();
                            ref.read(onboardingProvider.notifier).setName('');
                          },
                          icon: Container(
                            width: 20,
                            height: 20,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.chevron,
                              shape: BoxShape.circle,
                            ),
                            child: const AppIcon(
                              AppIconData.close,
                              size: 12,
                              color: AppColors.onFill,
                              strokeWidth: 3,
                            ),
                          ),
                        ),
                      Text(
                        '${state.name.characters.length}/$petNameMaxLength',
                        style: AppText.of(
                          AppFontSize.label,
                          weight: W.semibold,
                          color: AppColors.sub,
                        ),
                      ),
                    ],
                  ),
                ),
                suffixIconConstraints: const BoxConstraints(),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                  borderSide: state.name.isEmpty
                      ? const BorderSide(color: AppColors.border, width: 1.5)
                      : const BorderSide(color: AppColors.primary, width: 2),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.button),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              '나중에 MY에서 바꿀 수 있어요',
              style: AppText.of(AppFontSize.label, color: AppColors.sub),
            ),
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: name.isEmpty ? '이름을 입력해 주세요' : '${josaRo(name)} 할게요',
        onPressed: name.isEmpty ? null : submit,
      ),
    );
  }
}

/// 이름 입력칸 위아래 여백 (입력칸 높이를 시안에 맞추는 값)
const _fieldPadY = 17.0;
