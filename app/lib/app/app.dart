import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'phone_frame.dart';
import 'router.dart';
import 'theme.dart';
import '../core/notifications/meal_reminders.dart';
import '../core/notifications/attendance_reminders.dart';

/// 앱 화면 크기를 고정할 때 (화면 모음에서 작은 폰으로 그릴 때). null 이면 기기 크기.
final appViewSizeProvider = Provider<Size?>((ref) => null);

/// 브라우저 주소를 앱이 쓰지 않을 때 (화면 모음). 주소와 뒤로가기는 화면 모음이 맡는다.
final appQuietUrlProvider = Provider<bool>((ref) => false);

class DuckApp extends ConsumerWidget {
  const DuckApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewSize = ref.watch(appViewSizeProvider);
    final quietUrl = viewSize != null || ref.watch(appQuietUrlProvider);
    final router = ref.watch(routerProvider);
    // 밥 시간 알림을 지금 상태에 맞게 다시 예약한다
    ref.watch(mealReminderSyncProvider);
    ref.watch(attendanceReminderSyncProvider);
    return MaterialApp.router(
      title: '덕분에',
      theme: buildAppTheme(),
      routerDelegate: router.routerDelegate,
      routeInformationParser: router.routeInformationParser,
      // 화면 모음에서는 칸마다 앱이 따로 돌아서, 브라우저 주소를 바꾸지 않게 한다
      routeInformationProvider: quietUrl
          ? _QuietRouteInformation(router.routeInformationProvider)
          : router.routeInformationProvider,
      backButtonDispatcher: router.backButtonDispatcher,
      debugShowCheckedModeBanner: false,
      // 시스템 글자 크기는 1.3배까지만 따른다. 그 이상은 고정 높이 카드가 깨진다.
      builder: (context, child) {
        final app = MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: child!,
        );
        if (viewSize == null) return PhoneFrame(child: app);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            size: viewSize,
            padding: EdgeInsets.zero,
            viewPadding: EdgeInsets.zero,
            viewInsets: EdgeInsets.zero,
          ),
          child: app,
        );
      },
    );
  }
}

/// 브라우저 주소에 화면 경로를 적지 않는 RouteInformationProvider
class _QuietRouteInformation extends RouteInformationProvider {
  _QuietRouteInformation(this._inner);

  final RouteInformationProvider _inner;

  @override
  RouteInformation get value => _inner.value;

  @override
  void addListener(VoidCallback listener) => _inner.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _inner.removeListener(listener);

  @override
  void routerReportsNewRouteInformation(
    RouteInformation routeInformation, {
    RouteInformationReportingType type = RouteInformationReportingType.none,
  }) {}
}
