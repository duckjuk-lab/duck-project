import 'package:duck_app/app/router.dart';
import 'package:duck_app/core/session/session.dart';
import 'package:duck_app/features/onboarding/application/onboarding.dart';
import 'package:duck_app/features/quiz/application/quiz.dart';

/// 레이아웃·접근성 검사를 도는 전체 화면 목록
final allRoutes = [
  AppRoutes.login,
  AppRoutes.terms,
  AppRoutes.guardian,
  AppRoutes.petPick,
  AppRoutes.firstFeed,
  AppRoutes.firstPoint,
  AppRoutes.notifyAsk,
  AppRoutes.home,
  AppRoutes.benefit,
  AppRoutes.pet,
  AppRoutes.my,
  AppRoutes.attendanceReward,
  AppRoutes.adBonus,
  AppRoutes.roulette,
  AppRoutes.rewardOdds,
  AppRoutes.petGrown,
  AppRoutes.petStageUp,
  AppRoutes.interstitialAd,
  AppRoutes.pointStation,
  AppRoutes.quiz(QuizKind.daily),
  AppRoutes.quiz(QuizKind.brand),
  AppRoutes.exchange('iced-americano'),
  AppRoutes.exchange('gift-card-10000'),
  AppRoutes.coupon('sample-1'),
  AppRoutes.coupons,
  AppRoutes.points,
  AppRoutes.products,
  AppRoutes.inbox,
  AppRoutes.settings,
  AppRoutes.notificationSettings,
  AppRoutes.notices,
  AppRoutes.support,
  AppRoutes.supportAsk,
  AppRoutes.termsList,
  AppRoutes.termsDetail(TermsItem.privacy),
];

/// 화면을 열 수 있는 세션 (로그인 화면은 로그인 전, 온보딩 화면은 온보딩 중, 나머지는 다 마친 뒤)
SessionState sessionFor(String route) {
  if (route == AppRoutes.login) return const SessionState();
  if (onboardingPaths.contains(route)) {
    return const SessionState(loggedIn: true);
  }
  return const SessionState(loggedIn: true, onboarded: true);
}
