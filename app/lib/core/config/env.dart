enum AppEnv { local, dev, prod }

/// 빌드 시점에 `--dart-define-from-file=env/<환경>.json` 으로 주입되는 값.
///
/// 여기에는 공개되어도 되는 값(URL, publishable key)만 둔다.
/// service_role/secret key, 광고·교환 API secret 은 절대 앱에 넣지 않는다.
abstract final class Env {
  static const String _appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'local',
  );
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const bool firebaseEnabled = bool.fromEnvironment('FIREBASE_ENABLED');

  /// Google Cloud 의 "웹 애플리케이션" OAuth 클라이언트 ID (공개 값).
  /// Supabase 가 구글 ID 토큰을 검증할 때 이 값을 aud 로 본다.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// 둘러보기(시안 공유) 빌드. 서버 없이 예시 데이터로, 로그인·온보딩을 마친 상태로 연다.
  /// 웹 배포용: `--dart-define=DEMO=true` (docs/web-demo.md).
  static const bool demo = bool.fromEnvironment('DEMO');

  static AppEnv get appEnv => AppEnv.values.firstWhere(
    (e) => e.name == _appEnv,
    orElse: () => AppEnv.local,
  );

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
}
