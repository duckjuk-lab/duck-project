import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/auth_screen.dart';
import '../features/duck/presentation/duck_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/missions/presentation/missions_screen.dart';
import '../features/pets/presentation/pets_screen.dart';
import '../features/redemption/presentation/redemption_screen.dart';
import '../features/rewards/presentation/rewards_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const login = '/login';
  static const duck = '/duck';
  static const rewards = '/rewards';
  static const missions = '/missions';
  static const redemption = '/redemption';
  static const pets = '/pets';
  static const settings = '/settings';
}

/// 로그인 여부에 따른 redirect 는 S1(가입·로그인)에서 추가한다.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.duck,
        builder: (context, state) => const DuckScreen(),
      ),
      GoRoute(
        path: AppRoutes.rewards,
        builder: (context, state) => const RewardsScreen(),
      ),
      GoRoute(
        path: AppRoutes.missions,
        builder: (context, state) => const MissionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.redemption,
        builder: (context, state) => const RedemptionScreen(),
      ),
      GoRoute(
        path: AppRoutes.pets,
        builder: (context, state) => const PetsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
