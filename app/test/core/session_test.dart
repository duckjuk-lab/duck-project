import 'package:duck_app/app/router.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const out = SessionState();
  const onboarding = SessionState(loggedIn: true);
  const done = SessionState(loggedIn: true, onboarded: true);

  test('로그인 전에는 로그인 화면만 열린다', () {
    expect(sessionRedirect(out, AppRoutes.login), isNull);
    expect(sessionRedirect(out, AppRoutes.home), AppRoutes.login);
    expect(sessionRedirect(out, AppRoutes.terms), AppRoutes.login);
  });

  test('온보딩 중에는 홈으로 건너뛸 수 없다', () {
    expect(sessionRedirect(onboarding, AppRoutes.home), AppRoutes.terms);
    expect(sessionRedirect(onboarding, AppRoutes.login), AppRoutes.terms);
    for (final path in onboardingPaths) {
      expect(sessionRedirect(onboarding, path), isNull);
    }
  });

  test('온보딩을 마치면 로그인·온보딩 화면은 다시 보이지 않는다', () {
    expect(sessionRedirect(done, AppRoutes.login), AppRoutes.home);
    for (final path in onboardingPaths) {
      expect(sessionRedirect(done, path), AppRoutes.home);
    }
    expect(sessionRedirect(done, AppRoutes.home), isNull);
    expect(sessionRedirect(done, AppRoutes.my), isNull);
  });

  test('약관 전문은 언제든 열 수 있다', () {
    for (final s in [out, onboarding, done]) {
      expect(sessionRedirect(s, '/terms/privacy'), isNull);
    }
  });

  test('기기 저장소는 앱을 다시 열어도 세션을 기억한다', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await PrefsSessionStore(prefs).save(done);
    expect(PrefsSessionStore(prefs).load(), done);
  });
}
