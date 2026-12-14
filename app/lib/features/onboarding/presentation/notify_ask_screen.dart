import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/design/app_icon.dart';
import '../../../core/design/flow_scaffold.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/korean.dart';
import '../../../core/notifications/notification_permission.dart';
import '../../../core/session/session.dart';
import '../../pet/application/pet.dart';
import 'onboarding_widgets.dart';

/// 알림 허용 안내 (온보딩 마지막). 시스템 창을 띄우기 전에 왜 필요한지 먼저 말한다.
/// 한 번만 묻는다: 거절해도 다시 묻지 않고, 나중에 설정 > 알림에서 켤 수 있다.
class NotifyAskScreen extends ConsumerStatefulWidget {
  const NotifyAskScreen({super.key});

  @override
  ConsumerState<NotifyAskScreen> createState() => _NotifyAskScreenState();
}

class _NotifyAskScreenState extends ConsumerState<NotifyAskScreen> {
  bool _asking = false;

  Future<void> _finish({required bool ask}) async {
    if (ask) {
      setState(() => _asking = true);
      await ref.read(notificationPermissionProvider)();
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
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: _artSize,
                height: _artSize,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.primaryTint,
                  shape: BoxShape.circle,
                ),
                child: const AppIcon(
                  AppIconData.bell,
                  size: _bellSize,
                  color: AppColors.primaryStrong,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s32),
            OnboardingTitle(
              title: '밥 시간에\n알려 드릴까요?',
              description: keepAll(
                '아침·저녁 밥 시간에 ${josa(pet.name, '가', '이')} 기다린다고 알려 드려요. '
                '알림은 하루 3번을 넘지 않아요.',
              ),
            ),
          ],
        ),
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryCta(
            label: '알림 받기',
            onPressed: _asking ? null : () => _finish(ask: true),
          ),
          const SizedBox(height: AppSpace.s10),
          SubtleButton(label: '나중에 할게요', onPressed: () => _finish(ask: false)),
        ],
      ),
    );
  }
}

/// 헤더 자리 높이 (뒤로 가기 없는 화면)
const _headerHeight = 72.0;

/// 종 그림
const _artSize = 160.0;
const _bellSize = 72.0;
