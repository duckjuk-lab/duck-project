// `flutterfire configure` 를 실행하면 이 파일이 실제 설정으로 덮어써진다.
// 그 전까지는 FIREBASE_ENABLED=false 로 실행해야 한다 (docs/setup.md).
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
    'Firebase 미설정: docs/setup.md 의 flutterfire configure 단계를 먼저 실행하세요.',
  );
}
