import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

/// 걸음 기록을 읽을 수 있는지
enum StepsAccess {
  /// 아직 확인 전
  unknown,

  /// 허락받았다
  granted,

  /// 허락을 받아야 한다 ("걸음 연결" 버튼)
  notGranted,

  /// 이 휴대폰에서는 읽을 수 없다 (헬스 커넥트가 없거나 업데이트가 필요하다)
  unavailable,
}

/// 오늘 걸음 수를 읽는 곳 (Android 헬스 커넥트)
abstract interface class StepsSource {
  Future<StepsAccess> access();

  /// 헬스 커넥트 허락 화면을 띄운다. 허락받으면 true.
  Future<bool> request();

  /// [now] 날 0시부터 지금까지 걸음
  Future<int> today(DateTime now);
}

class HealthConnectSteps implements StepsSource {
  final _health = Health();
  bool _configured = false;

  static const _types = [HealthDataType.STEPS];
  static const _read = [HealthDataAccess.READ];

  Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<StepsAccess> access() async {
    await _configure();
    final status = await _health.getHealthConnectSdkStatus();
    if (status != HealthConnectSdkStatus.sdkAvailable) {
      return StepsAccess.unavailable;
    }
    final has = await _health.hasPermissions(_types, permissions: _read);
    return has ?? false ? StepsAccess.granted : StepsAccess.notGranted;
  }

  @override
  Future<bool> request() async {
    await _configure();
    return _health.requestAuthorization(_types, permissions: _read);
  }

  @override
  Future<int> today(DateTime now) async {
    await _configure();
    return _health.getTotalStepsInInterval(
      DateTime(now.year, now.month, now.day),
      now,
    );
  }
}

/// Android 에서만 (테스트·다른 플랫폼은 null)
final stepsSourceProvider = Provider<StepsSource?>((ref) {
  if (kIsWeb || !Platform.isAndroid) return null;
  return HealthConnectSteps();
});
