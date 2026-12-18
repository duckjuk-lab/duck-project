import type { ComponentType } from 'react';
import {
  AttendanceRewardScreen,
  BenefitScreen,
  FirstFeedScreen,
  FirstPointScreen,
  GuardianScreen,
  HomeScreen,
  InboxScreen,
  InquiryScreen,
  MainTabs,
  MyScreen,
  NoticesScreen,
  NotifyAskScreen,
  PetPickScreen,
  PetScreen,
  PointsScreen,
  QuizScreen,
  RootScreen,
  SettingsScreen,
  SupportScreen,
  TermsListScreen,
  LicensesScreen,
  NotificationSettingsScreen,
  WithdrawScreen,
  routes,
  type AppRoute,
  type TabId,
} from '@dukbune/features';

/** 주소 → 화면. 토스 앱의 pages/*.tsx 와 같은 짝이다 (새 화면을 만들면 여기에도 넣는다) */
export const screenFor: Record<AppRoute, ComponentType> = {
  [routes.root]: RootScreen,
  [routes.guardian]: GuardianScreen,
  [routes.petPick]: PetPickScreen,
  [routes.firstFeed]: FirstFeedScreen,
  [routes.firstPoint]: FirstPointScreen,
  [routes.notifyAsk]: NotifyAskScreen,
  [routes.pet]: PetScreen,
  [routes.quiz]: QuizScreen,
  [routes.attendance]: AttendanceRewardScreen,
  [routes.points]: PointsScreen,
  [routes.inbox]: InboxScreen,
  [routes.settings]: SettingsScreen,
  [routes.notices]: NoticesScreen,
  [routes.terms]: TermsListScreen,
  [routes.licenses]: LicensesScreen,
  [routes.notificationSettings]: NotificationSettingsScreen,
  [routes.withdraw]: WithdrawScreen,
  [routes.support]: SupportScreen,
  [routes.inquiry]: InquiryScreen,
};

const tabScreens = {
  home: () => <HomeScreen />,
  benefit: () => <BenefitScreen />,
  pet: () => <PetScreen />,
  my: () => <MyScreen />,
};

/** 탭 하나를 열어 둔 첫 화면 (화면 모음에서 혜택·펫·MY 탭을 바로 보려고) */
export function tabRoot(tab: TabId): ComponentType {
  return function TabRoot() {
    return <MainTabs screens={tabScreens} initial={tab} />;
  };
}
