import { createContext, useContext } from 'react';

/**
 * 화면 주소. 앱마다 라우트 등록 방법은 달라도(토스: Granite 파일 라우팅, 단독 앱: React Navigation)
 * 주소와 이동 약속은 같다. 화면은 이 주소로만 이동한다.
 */
export const routes = {
  /** 처음 화면: 온보딩을 마쳤으면 홈, 아니면 약관 */
  root: '/',
  /** 소셜 로그인 (단독 앱만. 토스는 토스 로그인) */
  login: '/login',
  agree: '/onboarding/terms',
  guardian: '/onboarding/guardian',
  petPick: '/onboarding/pet-pick',
  firstFeed: '/onboarding/first-feed',
  firstPoint: '/onboarding/first-point',
  notifyAsk: '/onboarding/notify-ask',
  pet: '/pet',
  quiz: '/quiz',
  brandQuiz: '/quiz/brand',
  /** 출석 뒤 보상 화면 */
  attendance: '/attendance',
  adBonus: '/ad-bonus',
  roulette: '/roulette',
  odds: '/odds',
  interstitial: '/ad/interstitial',
  pointStation: '/point-station',
  petStageUp: '/pet/stage-up',
  petGrown: '/pet/grown',
  products: '/products',
  exchange: '/exchange',
  coupon: '/coupon',
  coupons: '/coupons',
  points: '/points',
  inbox: '/inbox',
  settings: '/settings',
  notices: '/notices',
  terms: '/terms',
  termsDetail: '/terms/detail',
  /** 알림 설정 (기기 알림을 쓰는 앱만) */
  notificationSettings: '/notification-settings',
  licenses: '/licenses',
  withdraw: '/withdraw',
  support: '/support',
  inquiry: '/support/inquiry',
} as const;

export type AppRoute = (typeof routes)[keyof typeof routes];

export interface Navigator {
  /** 새 화면을 위에 쌓는다 */
  push(route: AppRoute): void;
  /** 쌓인 화면을 다 지우고 이 화면만 남긴다 (온보딩 끝, 로그아웃) */
  reset(route: AppRoute): void;
  back(): void;
  /** 뒤로 갈 화면이 있는지 */
  canGoBack(): boolean;
}

/** 앱이 넣어 주는 이동 훅. 화면 안에서 부른다 (내비게이션 문맥이 화면 안에만 있다) */
export type UseNavigator = () => Navigator;

const NavigatorHookContext = createContext<UseNavigator | null>(null);
export const NavigatorProvider = NavigatorHookContext.Provider;

export function useNavigator(): Navigator {
  const useAppNavigator = useContext(NavigatorHookContext);
  if (!useAppNavigator) throw new Error('useNavigator: NavigatorProvider 안에서 써야 해요');
  // 앱이 한 번 넣은 훅은 바뀌지 않아 훅 순서가 유지된다
  return useAppNavigator();
}
