import 'package:duck_app/app/router.dart';
import 'package:duck_app/features/onboarding/application/onboarding.dart';
import 'package:duck_app/features/quiz/application/quiz.dart';

/// 레이아웃·접근성 검사를 도는 전체 화면 목록
final allRoutes = [
  AppRoutes.login,
  AppRoutes.terms,
  AppRoutes.guardian,
  AppRoutes.petPick,
  AppRoutes.firstPoint,
  AppRoutes.home,
  AppRoutes.benefit,
  AppRoutes.pet,
  AppRoutes.my,
  AppRoutes.attendanceReward,
  AppRoutes.adBonus,
  AppRoutes.roulette,
  AppRoutes.rewardOdds,
  AppRoutes.petGrown,
  AppRoutes.interstitialAd,
  AppRoutes.invite,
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
  AppRoutes.termsList,
  AppRoutes.termsDetail(TermsItem.privacy),
];
