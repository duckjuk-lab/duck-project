import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';

const onboardingSteps = 3;

/// 온보딩 단계 머리: 뒤로(건너뛰기) + "N / 4" + 단계 막대.
/// 시안대로 뒤로 버튼은 온보딩을 건너뛰고 홈으로 간다.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s8,
        AppSpace.s8,
        AppSpace.s8,
        0,
      ),
      child: Column(
        children: [
          Row(
            children: [
              HeaderIconButton(
                icon: AppIconData.back,
                label: '건너뛰기',
                onTap: () => context.go(AppRoutes.home),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.s12),
                child: Text(
                  '$step / $onboardingSteps',
                  style: AppText.of(
                    AppFontSize.label,
                    weight: W.bold,
                    color: AppColors.sub,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s12,
              AppSpace.s6,
              AppSpace.s12,
              0,
            ),
            child: Row(
              children: [
                for (var i = 1; i <= onboardingSteps; i++) ...[
                  Expanded(
                    child: Container(
                      height: _stepBarHeight,
                      decoration: BoxDecoration(
                        color: i <= step ? AppColors.primary : AppColors.line,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  if (i < onboardingSteps) const SizedBox(width: AppSpace.s4),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 온보딩 제목 + 설명
class OnboardingTitle extends StatelessWidget {
  const OnboardingTitle({super.key, required this.title, this.description});

  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppText.of(
            AppFontSize.headline1,
            weight: W.heavy,
            leading: AppLeading.tight,
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: AppSpace.s10),
          Text(
            description!,
            style: AppText.of(
              AppFontSize.bodyLarge,
              color: AppColors.sub,
              leading: AppLeading.normal,
            ),
          ),
        ],
      ],
    );
  }
}

/// 둥근 네모 체크박스 (24, r7)
class SquareCheck extends StatelessWidget {
  const SquareCheck({super.key, required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDuration.press,
      width: AppSize.check,
      height: AppSize.check,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: checked ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.checkbox),
        border: checked
            ? null
            : Border.all(
                color: AppColors.checkboxBorder,
                width: AppStroke.checkbox,
              ),
      ),
      child: checked
          ? const AppIcon(
              AppIconData.check,
              size: AppIconSize.xs,
              color: AppColors.onPrimary,
              strokeWidth: AppIconStroke.heavy,
            )
          : null,
    );
  }
}

/// 고른 항목 표시 (연한 배경 + 2px 테두리)
BoxBorder? selectedBorder(bool selected) => selected
    ? Border.all(color: AppColors.primary, width: AppStroke.selected)
    : null;

/// 단계 표시 막대 높이
const _stepBarHeight = 4.0;
