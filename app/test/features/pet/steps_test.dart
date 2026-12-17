import 'package:duck_app/core/clock.dart';
import 'package:duck_app/features/pet/application/pet.dart';
import 'package:duck_app/features/pet/application/steps.dart';
import 'package:duck_app/features/pet/data/steps_source.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 헬스 커넥트 대신
class _FakeSteps implements StepsSource {
  StepsAccess current = StepsAccess.notGranted;
  int steps = 6120;
  int requests = 0;

  @override
  Future<StepsAccess> access() async => current;

  @override
  Future<bool> request() async {
    requests++;
    current = StepsAccess.granted;
    return true;
  }

  @override
  Future<int> today(DateTime now) async => steps;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 12, 18, 9);

  ProviderContainer make(StepsSource? source) {
    final c = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        stepsSourceProvider.overrideWithValue(source),
      ],
    );
    addTearDown(c.dispose);
    c.listen(stepsProvider, (_, _) {});
    return c;
  }

  test('허락 전에는 걸음 연결을 보이고, 연결하면 오늘 걸음을 읽는다', () async {
    final source = _FakeSteps();
    final c = make(source);
    await pumpEventQueue();
    expect(c.read(stepsProvider).canConnect, isTrue);
    expect(c.read(todayStepsProvider), 0);

    await c.read(stepsProvider.notifier).connect();
    expect(source.requests, 1);
    expect(c.read(stepsProvider).canConnect, isFalse);
    expect(c.read(todayStepsProvider), 6120);
  });

  test('헬스 커넥트가 없는 휴대폰에서는 연결 버튼을 보이지 않는다', () async {
    final c = make(_FakeSteps()..current = StepsAccess.unavailable);
    await pumpEventQueue();
    expect(c.read(stepsProvider).canConnect, isFalse);
    expect(c.read(todayStepsProvider), 0);
  });

  test('걸음을 읽을 수 없는 곳(둘러보기)은 예시 걸음', () {
    expect(make(null).read(todayStepsProvider), sampleSteps);
  });
}
