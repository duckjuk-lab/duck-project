import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/ads/interstitial_ad_screen.dart';
import '../core/design/tokens.dart';
import '../core/session/session.dart';
import '../features/benefit/presentation/benefit_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/inbox/presentation/inbox_screen.dart';
import '../features/my/presentation/my_screen.dart';
import '../features/onboarding/application/onboarding.dart';
import '../features/onboarding/presentation/first_feed_screen.dart';
import '../features/onboarding/presentation/first_point_screen.dart';
import '../features/onboarding/presentation/notify_ask_screen.dart';
import '../features/onboarding/presentation/guardian_screen.dart';
import '../features/onboarding/presentation/login_screen.dart';
import '../features/onboarding/presentation/pet_pick_screen.dart';
import '../features/onboarding/presentation/terms_screen.dart';
import '../features/pet/presentation/pet_screen.dart';
import '../features/quiz/application/quiz.dart';
import '../features/quiz/presentation/quiz_screen.dart';
import '../features/quiz/presentation/quiz_series_screen.dart';
import '../features/redemption/presentation/coupon_screen.dart';
import '../features/redemption/presentation/coupons_screen.dart';
import '../features/redemption/presentation/exchange_screen.dart';
import '../features/redemption/presentation/products_screen.dart';
import '../features/rewards/presentation/ad_bonus_screen.dart';
import '../features/rewards/presentation/attendance_reward_screen.dart';
import '../features/rewards/presentation/points_screen.dart';
import '../features/pet/presentation/pet_grown_screen.dart';
import '../features/pet/presentation/pet_stage_up_screen.dart';
import '../features/rewards/presentation/reward_odds_screen.dart';
import '../features/rewards/presentation/roulette_screen.dart';
import '../features/benefit/presentation/point_station_screen.dart';
import '../features/settings/presentation/notices_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/withdraw_screen.dart';
import '../features/my/presentation/our_pet_screen.dart';
import '../features/support/presentation/support_screen.dart';
import 'shell.dart';
import '../features/my/presentation/badges_screen.dart';
import '../features/pet/presentation/pet_dex_screen.dart';
import '../features/pet/presentation/decor_shop_screen.dart';

abstract final class AppRoutes {
  // 온보딩
  static const login = '/login';
  static const terms = '/onboarding/terms';
  static const guardian = '/onboarding/guardian';
  static const petPick = '/onboarding/pet';
  static const firstFeed = '/onboarding/feed';
  static const firstPoint = '/onboarding/start';
  static const notifyAsk = '/onboarding/notify';

  // 하단 탭
  static const home = '/home';
  static const benefit = '/benefit';
  static const pet = '/pet';
  static const my = '/my';

  // 탭 위 전체 화면
  static const attendanceReward = '/reward/attendance';
  static const adBonus = '/reward/ad';
  static const roulette = '/reward/roulette';
  static const rewardOdds = '/reward/odds';
  static const petGrown = '/reward/pet-grown';
  static const dex = '/my/dex';
  static const nextPet = '/next-pet';
  static const decor = '/decor';
  static const petStageUp = '/reward/pet-stage-up';
  static const interstitialAd = '/ad/interstitial';
  static const pointStation = '/point-station';
  static String quiz(QuizKind kind) => '/quiz/${kind.name}';

  /// 퀴즈 시리즈 (하루 1문제)
  static String quizSeries(String id) => '/quiz-series/$id';
  static String exchange(String productId) => '/exchange/$productId';
  static String coupon(String couponId) => '/coupon/$couponId';

  // MY·설정에서 여는 화면
  static const coupons = '/coupons';
  static const points = '/points';
  static const products = '/products';

  /// 지금 바꿀 수 있는 상품만 보는 목록
  static const affordableProducts = '/products?filter=affordable';
  static const inbox = '/inbox';
  static const settings = '/settings';
  static const notificationSettings = '/settings/notifications';
  static const withdraw = '/settings/withdraw';
  static const badges = '/my/badges';
  static const ourPet = '/my/our-pet';
  static const notices = '/notices';
  static const support = '/support';
  static const supportAsk = '/support/ask';
  static const termsList = '/terms';
  static String termsDetail(TermsItem item) => '/terms/${item.name}';
}

/// 온보딩 단계 화면 (로그인 뒤, 온보딩을 마치기 전에만 연다)
const onboardingPaths = {
  AppRoutes.terms,
  AppRoutes.guardian,
  AppRoutes.petPick,
  AppRoutes.firstFeed,
  AppRoutes.firstPoint,
  AppRoutes.notifyAsk,
};

/// 세션에 맞는 화면으로 보낸다. 그대로 두면 null.
/// - 로그인 전: 로그인 화면만
/// - 로그인했지만 온보딩 전: 온보딩 단계만 (건너뛰고 홈으로 갈 수 없다)
/// - 온보딩까지 마침: 로그인·온보딩 화면은 다시 보이지 않는다
/// 약관 전문(/terms/...)은 언제든 열 수 있다.
String? sessionRedirect(SessionState session, String location) {
  if (location.startsWith('${AppRoutes.termsList}/')) return null;
  if (!session.loggedIn) {
    return location == AppRoutes.login ? null : AppRoutes.login;
  }
  if (!session.onboarded) {
    return onboardingPaths.contains(location) ? null : AppRoutes.terms;
  }
  if (location == AppRoutes.login || onboardingPaths.contains(location)) {
    return AppRoutes.home;
  }
  return null;
}

/// 화면 모음(갤러리)에서 칸마다 처음 열 화면. null 이면 홈부터, 웹 주소가 있으면 그 화면부터.
final initialLocationProvider = Provider<String?>((ref) => null);

final routerProvider = Provider<GoRouter>((ref) {
  // 로그인·온보딩 상태가 바뀌면 redirect 를 다시 계산한다
  final refresh = ValueNotifier(0);
  ref
    ..listen(sessionProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: ref.read(initialLocationProvider) ?? AppRoutes.home,
    // 화면 모음에서는 브라우저 주소(#/gallery)가 아니라 칸마다 정한 화면부터
    overridePlatformDefaultLocation: ref.read(initialLocationProvider) != null,
    refreshListenable: refresh,
    redirect: (context, state) =>
        sessionRedirect(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.terms,
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: AppRoutes.guardian,
        builder: (context, state) => const GuardianScreen(),
      ),
      GoRoute(
        path: AppRoutes.petPick,
        builder: (context, state) => const PetPickScreen(),
      ),
      GoRoute(
        path: AppRoutes.firstFeed,
        builder: (context, state) => const FirstFeedScreen(),
      ),
      GoRoute(
        path: AppRoutes.firstPoint,
        builder: (context, state) => const FirstPointScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifyAsk,
        builder: (context, state) => const NotifyAskScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.benefit,
                builder: (context, state) => const BenefitScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pet,
                builder: (context, state) => const PetScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.my,
                builder: (context, state) => const MyScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.attendanceReward,
        pageBuilder: (context, state) =>
            _rewardPage(state, const AttendanceRewardScreen()),
      ),
      GoRoute(
        path: AppRoutes.adBonus,
        pageBuilder: (context, state) =>
            _rewardPage(state, const AdBonusScreen()),
      ),
      GoRoute(
        path: AppRoutes.roulette,
        pageBuilder: (context, state) =>
            _rewardPage(state, const RouletteScreen()),
      ),
      GoRoute(
        path: AppRoutes.interstitialAd,
        pageBuilder: (context, state) =>
            _rewardPage(state, const InterstitialAdScreen()),
      ),
      GoRoute(
        path: AppRoutes.dex,
        builder: (context, state) => const PetDexScreen(),
      ),
      GoRoute(
        path: AppRoutes.decor,
        builder: (context, state) => const DecorShopScreen(),
      ),
      GoRoute(
        path: AppRoutes.nextPet,
        builder: (context, state) => const NextPetScreen(),
      ),
      GoRoute(
        path: AppRoutes.petGrown,
        pageBuilder: (context, state) =>
            _rewardPage(state, const PetGrownScreen()),
      ),
      GoRoute(
        path: AppRoutes.petStageUp,
        pageBuilder: (context, state) =>
            _rewardPage(state, const PetStageUpScreen()),
      ),
      GoRoute(
        path: AppRoutes.rewardOdds,
        builder: (context, state) => const RewardOddsScreen(),
      ),
      GoRoute(
        path: AppRoutes.pointStation,
        builder: (context, state) => const PointStationScreen(),
      ),
      GoRoute(
        path: '/quiz-series/:id',
        builder: (context, state) =>
            QuizSeriesScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/quiz/:kind',
        pageBuilder: (context, state) => _rewardPage(
          state,
          QuizScreen(
            kind: QuizKind.values.firstWhere(
              (k) => k.name == state.pathParameters['kind'],
              orElse: () => QuizKind.daily,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/exchange/:productId',
        builder: (context, state) =>
            ExchangeScreen(productId: state.pathParameters['productId']!),
      ),
      GoRoute(
        path: '/coupon/:couponId',
        builder: (context, state) =>
            CouponScreen(couponId: state.pathParameters['couponId']!),
      ),
      GoRoute(
        path: AppRoutes.coupons,
        builder: (context, state) => const CouponsScreen(),
      ),
      GoRoute(
        path: AppRoutes.points,
        builder: (context, state) => const PointsScreen(),
      ),
      GoRoute(
        path: AppRoutes.products,
        builder: (context, state) => ProductsScreen(
          affordableOnly: state.uri.queryParameters['filter'] == 'affordable',
        ),
      ),
      GoRoute(
        path: AppRoutes.inbox,
        builder: (context, state) => const InboxScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.badges,
        builder: (context, state) => const BadgesScreen(),
      ),
      GoRoute(
        path: AppRoutes.ourPet,
        builder: (context, state) => const OurPetScreen(),
      ),
      GoRoute(
        path: AppRoutes.withdraw,
        builder: (context, state) => const WithdrawScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notices,
        builder: (context, state) => const NoticesScreen(),
      ),
      GoRoute(
        path: AppRoutes.support,
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: AppRoutes.supportAsk,
        builder: (context, state) => const SupportAskScreen(),
      ),
      GoRoute(
        path: AppRoutes.termsList,
        builder: (context, state) => const TermsListScreen(),
      ),
      GoRoute(
        path: '/terms/:item',
        builder: (context, state) => TermsDetailScreen(
          item: TermsItem.values.firstWhere(
            (t) => t.name == state.pathParameters['item'],
            orElse: () => TermsItem.service,
          ),
        ),
      ),
    ],
  );
});

/// 전체 화면 흐름 닫기: 쌓인 화면이 있으면 pop, 없으면(딥링크 등) [fallback] 으로
extension FlowNavigation on BuildContext {
  void closeFlow([String fallback = AppRoutes.home]) {
    if (canPop()) {
      pop();
    } else {
      go(fallback);
    }
  }
}

/// 보상·퀴즈처럼 잠깐 열었다 닫는 화면은 아래에서 올라온다
CustomTransitionPage<void> _rewardPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppDuration.sheetIn,
    reverseTransitionDuration: AppDuration.sheetOut,
    transitionsBuilder: (context, animation, secondary, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}
