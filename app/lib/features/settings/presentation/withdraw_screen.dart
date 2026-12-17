import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/feedback.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/session/session.dart';
import '../../onboarding/presentation/onboarding_widgets.dart';
import '../../redemption/application/catalog.dart';
import '../../rewards/application/wallet.dart';
import '../data/withdrawal_repository.dart';

/// 탈퇴: 사라지는 것 안내 → 이유 묻기(선택 1개) → 확인 (기획서 3-11)
class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key});

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  WithdrawReason? _reason;
  bool _checked = false;
  bool _sending = false;

  Future<void> _withdraw() async {
    final ok = await showConfirmSheet(
      context,
      title: '정말 탈퇴할까요?',
      message: '탈퇴하면 되돌릴 수 없어요.',
      confirmLabel: '탈퇴하기',
    );
    if (!ok || !mounted) return;
    setState(() => _sending = true);
    try {
      await ref.read(withdrawalRepositoryProvider)?.withdraw(_reason);
    } catch (e) {
      debugPrint('[withdraw] 탈퇴 실패: $e');
      if (mounted) {
        setState(() => _sending = false);
        showToast(context, '탈퇴하지 못했어요. 잠시 뒤 다시 해 주세요');
      }
      return;
    }
    if (!mounted) return;
    unawaited(ref.read(sessionProvider.notifier).logOut());
    showToast(context, '탈퇴했어요. 그동안 함께해 주셔서 고마워요');
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final points = ref.watch(walletProvider.select((w) => w.points));
    final coupons = ref.watch(couponProvider.select((c) => c.coupons.length));

    return FlowScaffold(
      title: '탈퇴하기',
      onLeading: () => context.closeFlow(AppRoutes.settings),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s20,
          AppSpace.s12,
          AppSpace.s20,
          AppSpace.s24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '탈퇴하면 사라져요',
              style: AppText.of(AppFontSize.title3, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s12),
            Container(
              padding: const EdgeInsets.all(AppSpace.s16),
              decoration: BoxDecoration(
                color: AppColors.wrongTint,
                borderRadius: BorderRadius.circular(AppRadius.tile),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in [
                    '포인트 ${formatPoint(points)}',
                    '기프티콘 $coupons개 (받기 전·쓰기 전 것 포함)',
                    '키우던 펫과 먹이',
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpace.s2,
                      ),
                      child: Text(
                        '· $line',
                        style: AppText.of(
                          AppFontSize.body,
                          weight: W.bold,
                          color: AppColors.wrongText,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpace.s6),
                  Text(
                    '포인트는 탈퇴 전에 교환해 주세요. 같은 계정으로 다시 가입해도 돌아오지 않아요.',
                    style: AppText.of(
                      AppFontSize.label,
                      color: AppColors.sub,
                      leading: AppLeading.normal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s28),
            Text(
              '떠나는 이유를 알려 주세요 (선택)',
              style: AppText.of(AppFontSize.subtitle, weight: W.heavy),
            ),
            const SizedBox(height: AppSpace.s4),
            Text(
              '누가 고른 건지는 남기지 않고, 더 나은 덕분에를 만드는 데만 써요',
              style: AppText.of(AppFontSize.label, color: AppColors.sub),
            ),
            const SizedBox(height: AppSpace.s12),
            for (final r in WithdrawReason.values) ...[
              Pressable(
                onTap: () => setState(() => _reason = _reason == r ? null : r),
                radius: AppRadius.input,
                color: _reason == r ? AppColors.primaryTint : AppColors.bg,
                border: selectedBorder(_reason == r),
                selected: _reason == r,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s16,
                  vertical: AppSpace.s14,
                ),
                child: Text(
                  r.label,
                  style: AppText.of(AppFontSize.body, weight: W.semibold),
                ),
              ),
              const SizedBox(height: AppSpace.s8),
            ],
            const SizedBox(height: AppSpace.s16),
            Pressable(
              onTap: () => setState(() => _checked = !_checked),
              radius: AppRadius.input,
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
              child: Row(
                children: [
                  SquareCheck(checked: _checked),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: Text(
                      '포인트와 기프티콘이 모두 사라지는 걸 확인했어요',
                      style: AppText.of(AppFontSize.body, weight: W.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottom: PrimaryCta(
        label: '탈퇴하기',
        onPressed: _checked && !_sending ? _withdraw : null,
      ),
    );
  }
}
