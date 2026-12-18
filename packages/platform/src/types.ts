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
  capabilities: Capabilities;
  auth: AuthService;
  ads: AdService;
  offerwall: OfferwallService;
  share: ShareService;
  notify: NotifyService;
  device: DeviceService;
  analytics: AnalyticsService;
  storage: StorageService;
}
