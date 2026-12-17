import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/onboarding.dart';
import 'birth_year_picker.dart';
import 'onboarding_widgets.dart';

/// 약관 동의 (시안 OnbTerms)
class TermsScreen extends ConsumerWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final controller = ref.read(onboardingProvider.notifier);

    return FlowScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s16,
          AppSpace.s20,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OnboardingTitle(title: '덕분에를 시작하려면\n동의가 필요해요'),
            const SizedBox(height: AppSpace.s28),
            Pressable(
              onTap: controller.toggleAllRequired,
              height: _allRowHeight,
              radius: AppRadius.tile,
              color: AppColors.bg,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              child: Row(
                children: [
                  SquareCheck(checked: state.requiredAgreed),
                  const SizedBox(width: AppSpace.s12),
                  Text(
                    '필수 항목 모두 동의',
                    style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            _BirthYearRow(
              year: state.birthYear,
              ok: state.agreed.contains(TermsItem.age),
              onTap: () async {
                final year = await pickBirthYear(context, ref);
                if (year != null) controller.setBirthYear(year);
              },
            ),
            for (final item in TermsItem.values)
              if (item != TermsItem.age)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Pressable(
                          onTap: () => controller.toggle(item),
                          radius: AppRadius.input,
                          padding: const EdgeInsets.symmetric(
                            vertical: _rowPadY,
                            horizontal: AppSpace.s4,
                          ),
                          child: Row(
                            children: [
                              SquareCheck(checked: state.agreed.contains(item)),
                              const SizedBox(width: AppSpace.s12),
                              Text(
                                item.required ? '필수' : '선택',
                                style: AppText.of(
                                  AppFontSize.bodyLarge,
                                  weight: W.bold,
                                  color: item.required
                                      ? AppColors.primaryStrong
                                      : AppColors.sub,
                                ),
                              ),
                              const SizedBox(width: AppSpace.s6),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: AppText.of(AppFontSize.bodyLarge),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (item.hasDetail)
                        TextLink(
                          '보기',
                          onTap: () =>
                              context.push(AppRoutes.termsDetail(item)),
                        ),
                    ],
                  ),
                ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s16,
                AppSpace.s12,
                AppSpace.s16,
                0,
              ),
              child: Text(
                '선택 항목은 동의하지 않아도 모든 기능을 쓸 수 있어요.',
                style: AppText.of(
                  AppFontSize.caption,
                  color: AppColors.sub,
                  leading: AppLeading.normal,
                ),
              ),
            ),
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: '다음',
        onPressed: state.requiredAgreed
            ? () => context.push(AppRoutes.guardian)
            : null,
      ),
    );
  }
}

/// 필수: 출생연도 (만 14세 이상인지 이걸로 본다, 확정안 #11)
class _BirthYearRow extends StatelessWidget {
  const _BirthYearRow({
    required this.year,
    required this.ok,
    required this.onTap,
  });

  final int? year;
  final bool ok;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final y = year;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            onTap: onTap,
            radius: AppRadius.input,
            padding: const EdgeInsets.symmetric(
              vertical: _rowPadY,
              horizontal: AppSpace.s4,
            ),
            child: Row(
              children: [
                SquareCheck(checked: ok),
                const SizedBox(width: AppSpace.s12),
                Text(
                  '필수',
                  style: AppText.of(
                    AppFontSize.bodyLarge,
                    weight: W.bold,
                    color: AppColors.primaryStrong,
                  ),
                ),
                const SizedBox(width: AppSpace.s6),
                Expanded(
                  child: Text(
                    y == null ? '출생연도 고르기 (만 14세 이상)' : '$y년생',
                    style: AppText.of(AppFontSize.bodyLarge),
                  ),
                ),
              ],
            ),
          ),
          if (y != null && !ok)
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpace.s4,
                bottom: AppSpace.s8,
              ),
              child: Text(
                '만 14세부터 가입할 수 있어요',
                style: AppText.of(AppFontSize.label, color: AppColors.danger),
              ),
            ),
        ],
      ),
    );
  }
}

/// 약관 줄 위아래 여백 (줄 높이를 48 로 맞추는 값)
const _rowPadY = 13.0;

/// 전체 동의 줄 높이
const _allRowHeight = 60.0;
