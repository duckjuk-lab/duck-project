import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/env.dart';
import '../core/session/session.dart';
import '../features/onboarding/data/consent_repository.dart';
import '../firebase_options.dart';
import 'app.dart';
import 'gallery.dart';
import '../features/my/application/our_pet.dart';
import '../features/pet/application/decor.dart';
import '../core/notifications/meal_reminders.dart';
import '../features/settings/application/notification_prefs.dart';
import '../core/notifications/attendance_reminders.dart';
import '../core/storage/day_store.dart';
import '../core/storage/local_store.dart';

/// 앱 시작 시 한 번 실행되는 초기화.
///
/// 환경값은 `--dart-define-from-file=env/<환경>.json` 으로 전달한다 (docs/setup.md).
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 카드 높이가 세로 화면 기준이라 세로로 고정한다
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Crashlytics 는 웹을 지원하지 않는다
  if (Env.firebaseEnabled && !kIsWeb) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  if (Env.hasSupabase) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabasePublishableKey,
    );
  } else {
    debugPrint('[bootstrap] SUPABASE_URL 미설정 — 서버 기능 없이 실행합니다.');
  }

  // 둘러보기 웹에서 #/gallery 로 열면 모든 화면을 한 페이지에 모아 보여 준다
  if (Env.demo && Uri.base.fragment.startsWith('/gallery')) {
    runApp(const GalleryApp());
    return;
  }

  // 로그인·온보딩 상태는 기기에 저장해 다시 열어도 유지한다
  // 둘러보기는 새로 열 때마다 홈부터 같은 예시로 보여 준다 (기기에 저장하지 않음)
  final prefs = Env.demo ? null : await SharedPreferences.getInstance();
  final SessionStore store = prefs == null
      ? MemorySessionStore(const SessionState(loggedIn: true, onboarded: true))
      : PrefsSessionStore(prefs);
  runApp(
    ProviderScope(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        // 우리 아이 사진·생일은 이 기기에만 둔다
        if (prefs != null)
          ourPetStoreProvider.overrideWithValue(PrefsOurPetStore(prefs)),
        // 오늘 퀴즈 답·오늘 연 상자는 같은 날 다시 켜도 이어진다
        if (prefs != null)
          dayStoreProvider.overrideWithValue(PrefsDayStore(prefs)),
        // 펫 상태와 서버에 아직 없는 포인트도 다시 켜도 남는다
        if (prefs != null)
          localStoreProvider.overrideWithValue(PrefsLocalStore(prefs)),
        // 꾸미기 조각·아이템도 이 기기에 남긴다
        if (prefs != null)
          decorStoreProvider.overrideWithValue(PrefsDecorStore(prefs)),
        // 알림 설정도 이 기기에 남기고, 밥 시간 알림은 휴대폰이 직접 울린다 (Android)
        if (prefs != null)
          notificationPrefsStoreProvider.overrideWithValue(
            PrefsNotificationPrefsStore(prefs),
          ),
        if (prefs != null &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android)
          mealReminderSchedulerProvider.overrideWithValue(LocalMealReminders()),
        if (prefs != null &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android)
          attendanceReminderSchedulerProvider.overrideWithValue(
            LocalAttendanceReminders(),
          ),
        // 온보딩을 마쳤는지는 서버의 필수 약관 동의 기록으로 판단한다
        serverOnboardedProvider.overrideWith(
          (ref) => ref.watch(consentRepositoryProvider)?.hasRequired,
        ),
      ],
      child: const DuckApp(),
    ),
  );
}
