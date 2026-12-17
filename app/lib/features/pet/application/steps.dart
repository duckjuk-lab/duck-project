import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../rewards/data/wallet_repository.dart';
import '../data/steps_source.dart';

/// 오늘 걸음과 걸음 기록을 읽을 수 있는지
class StepsState {
  const StepsState({required this.steps, required this.access});

  final int steps;
  final StepsAccess access;

  /// "걸음 연결" 버튼을 보여 줄지
  bool get canConnect => access == StepsAccess.notGranted;
}

/// 시안 예시 걸음 (둘러보기·테스트용)
const sampleSteps = 3240;

/// 오늘 걸음 수. 헬스 커넥트에서 읽고, 앱으로 돌아올 때마다 다시 읽는다.
class StepsController extends Notifier<StepsState> {
  @override
  StepsState build() {
    final source = ref.watch(stepsSourceProvider);
    if (source == null) {
      // 서버 회원은 예시 걸음을 보이지 않는다
      final sample = ref.read(walletRepositoryProvider) == null;
      return StepsState(
        steps: sample ? sampleSteps : 0,
        access: StepsAccess.unavailable,
      );
    }
    final lifecycle = AppLifecycleListener(
      onResume: () => unawaited(refresh()),
    );
    ref.onDispose(lifecycle.dispose);
    unawaited(refresh());
    return const StepsState(steps: 0, access: StepsAccess.unknown);
  }

  Future<void> refresh() async {
    final source = ref.read(stepsSourceProvider);
    if (source == null) return;
    try {
      final access = await source.access();
      final steps = access == StepsAccess.granted
          ? await source.today(ref.read(clockProvider)())
          : 0;
      if (ref.mounted) state = StepsState(steps: steps, access: access);
    } catch (e) {
      debugPrint('[steps] 걸음을 읽지 못했어요: $e');
    }
  }

  /// 헬스 커넥트 허락을 받고 다시 읽는다
  Future<void> connect() async {
    final source = ref.read(stepsSourceProvider);
    if (source == null) return;
    try {
      await source.request();
    } catch (e) {
      debugPrint('[steps] 걸음 연결 실패: $e');
    }
    await refresh();
  }
}

final stepsProvider = NotifierProvider<StepsController, StepsState>(
  StepsController.new,
);
