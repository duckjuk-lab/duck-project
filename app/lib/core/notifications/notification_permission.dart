import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 알림 권한을 묻는다 (Android 13+ 시스템 창). 허용하면 true.
/// Firebase 가 없으면(웹, 테스트, Firebase 설정 전) 묻지 않고 false.
Future<bool> requestNotificationPermission() async {
  if (kIsWeb || Firebase.apps.isEmpty) return false;
  try {
    final settings = await FirebaseMessaging.instance.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  } catch (e) {
    debugPrint('[push] 알림 권한을 묻지 못했어요: $e');
    return false;
  }
}

/// 테스트에서 바꿔 끼울 수 있게 provider 로 둔다
final notificationPermissionProvider = Provider<Future<bool> Function()>(
  (ref) => requestNotificationPermission,
);
