/**
 * 플랫폼마다 다른 기능의 약속 (기획서 "플랫폼별로 달라지는 부분" 9가지 + 저장소).
 * 화면(packages/features)은 이 인터페이스만 부르고, 구현은 apps/<앱>/src/adapters 가 끼운다.
 */

export type Channel = 'toss' | 'app';

/** 한쪽에만 있는 기능. 화면은 `if (isToss)` 대신 이 값을 보고 메뉴를 숨긴다. */
export interface Capabilities {
  offerwall: boolean;
  steps: boolean;
  /** 기기 안에서 예약하는 알림 (밥 시간·출석 리마인더) */
  localNotifications: boolean;
  /** 스토어 리뷰 요청 */
  storeReview: boolean;
  /** 앱을 띄운 곳이 내비게이션 바(뒤로가기·닫기)를 그린다 (토스). 그러면 화면은 자체 뒤로 버튼을 숨긴다 */
  hostNavigationBar: boolean;
  /** 하단 탭바를 띄운(플로팅) 형태로 그린다 (토스 검수 기준) */
  floatingTabBar: boolean;
  /** 앱 밖 링크(카카오톡 채널 등)를 열 수 있다. 토스 미니앱은 intoss:// 밖으로 보내지 않는다 (검수) */
  externalLinks: boolean;
  /** 로그인 화면에 보여 줄 수단 */
  signInMethods: readonly SignInMethod[];
}

export type SignInMethod = 'toss' | 'kakao' | 'google' | 'apple';

export interface AuthService {
  /** 로그인하고 Supabase 세션을 만든다. 실패하면 throw */
  signIn(method: SignInMethod): Promise<void>;
  signOut(): Promise<void>;
}

export interface RewardedAdResult {
  /** 끝까지 봤는지. true 일 때만 서버에 보상을 요청한다 */
  rewarded: boolean;
  /** 광고사가 준 확인 값 (서버가 검증) */
  token?: string;
  /** 보상이 없을 때 이유 */
  reason?: 'not_loaded' | 'closed_early' | 'unavailable';
}

export interface AdService {
  /** placement: 화면 속 광고 자리 (예: 'roulette_extra'). 어느 회사 광고인지는 서버 설정이 정한다 */
  showRewarded(placement: string): Promise<RewardedAdResult>;
  /**
   * 이 자리에 광고를 낼 수 있는지 (미리 불러 두기도 한다). false 면 화면은 광고 버튼을 숨긴다.
   * 예: 토스는 자연 유입 500명 전이면 광고가 막혀 있다 (SDK 에러 1005). 잠깐의 네트워크 실패는 true 로 둔다.
   */
  isAvailable(placement: string): Promise<boolean>;
}

export interface OfferwallService {
  open(): Promise<void>;
}

export interface ShareService {
  /** 친구 초대 링크 공유 */
  invite(params: { message: string }): Promise<void>;
}

export interface NotifyService {
  /** 알림 권한을 묻는다. 허용되면 true */
  requestPermission(): Promise<boolean>;
}

export interface DeviceService {
  /** 오늘 걸음 수. 읽을 수 없으면 null */
  todaySteps(): Promise<number | null>;
}

export interface HapticsService {
  /** 가벼운 진동 한 번. 기기에 없으면 아무 일도 하지 않는다 */
  light(): void;
}

export interface AnalyticsService {
  track(event: string, params?: Record<string, string | number | boolean>): void;
}

/**
 * 기기 저장소. 토스 Storage SDK 가 비동기라 모든 메서드를 async 로 둔다.
 */
export interface StorageService {
  getItem(key: string): Promise<string | null>;
  setItem(key: string, value: string): Promise<void>;
  removeItem(key: string): Promise<void>;
}

export interface Platform {
  channel: Channel;
  /** 설정 화면에 보이는 앱 버전 */
  appVersion: string;
  capabilities: Capabilities;
  auth: AuthService;
  ads: AdService;
  offerwall: OfferwallService;
  share: ShareService;
  notify: NotifyService;
  device: DeviceService;
  haptics: HapticsService;
  analytics: AnalyticsService;
  storage: StorageService;
}
