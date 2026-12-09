import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../application/onboarding.dart';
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
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const OnboardingTitle(title: '덕분에를 시작하려면\n동의가 필요해요'),
            const SizedBox(height: 28),
            Pressable(
              onTap: controller.toggleAllRequired,
              height: 60,
              radius: AppRadius.tile,
              color: AppColors.bg,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  SquareCheck(checked: state.requiredAgreed),
                  const SizedBox(width: 12),
                  Text('필수 항목 모두 동의', style: AppText.of(17, weight: W.heavy)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (final item in TermsItem.values)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Pressable(
                        onTap: () => controller.toggle(item),
                        radius: AppRadius.input,
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                          horizontal: 4,
                        ),
                        child: Row(
                          children: [
                            SquareCheck(checked: state.agreed.contains(item)),
                            const SizedBox(width: 12),
                            Text(
                              item.required ? '필수' : '선택',
                              style: AppText.of(
                                16,
                                weight: W.bold,
                                color: item.required
                                    ? AppColors.primaryStrong
                                    : AppColors.sub,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(item.label, style: AppText.of(16)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (item.hasDetail)
                      TextLink(
                        '보기',
                        onTap: () => context.push(AppRoutes.termsDetail(item)),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                '선택 항목은 동의하지 않아도 모든 기능을 쓸 수 있어요.',
                style: AppText.of(13, color: AppColors.sub, lineHeight: 19),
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
