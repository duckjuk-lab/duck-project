import { appLogin, generateHapticFeedback, getTossShareLink, loadFullScreenAd, share, showFullScreenAd, Storage } from '@apps-in-toss/framework';
import packageJson from '../../package.json';
import { createApi, createApiClient, createMockApi, type Api, type ApiClient } from '@dukbune/api';
import { createMockPlatform, type Platform } from '@dukbune/platform';
import { supabaseConfig } from '../config';
import { adGroupResolver, createTossAds } from './ads';
import { createTossAuth } from './auth';
import { createTossHaptics } from './haptics';
import { createTossShare } from './share';
import { createTossStorage } from './storage';

/**
 * 앱인토스 어댑터. 화면은 이 객체만 보고, 토스 SDK 는 이 폴더에서만 import 한다.
 * - auth: 토스 로그인 → Edge Function toss-login → Supabase 세션
 * - ads: loadFullScreenAd · showFullScreenAd, userEarnedReward 때만 rewarded
 * - haptics: generateHapticFeedback · share: 토스 공유 링크 · storage: 토스 Storage SDK
 * - offerwall·만보기·기기 알림은 미니앱에 없다 (capabilities 가 꺼져 있다). analytics 는 콘솔 연결 뒤
 *
 * 서버 설정(config.ts)이 비어 있으면 전부 가짜로 돈다: 토스 SDK 를 부르지 않는다.
 */
export interface TossRuntime {
  platform: Platform;
  api: Api;
  /** 실제 서버에 붙었을 때만 있다 (세션 확인용) */
  client: ApiClient | null;
}

/** 설정 화면의 앱 버전 (apps/toss/package.json) */
const appVersion = packageJson.version;

export function createTossRuntime(): TossRuntime {
  if (!supabaseConfig) {
    return { platform: createMockPlatform({ channel: 'toss', appVersion }), api: createMockApi(), client: null };
  }
  const storage = createTossStorage(Storage);
  const client = createApiClient({ supabaseUrl: supabaseConfig.url, supabaseKey: supabaseConfig.publishableKey, storage });
  const api = createApi(client);
  const platform = createMockPlatform({
    channel: 'toss',
    appVersion,
    auth: createTossAuth({ sdk: { appLogin }, client }),
    ads: createTossAds({ sdk: { load: loadFullScreenAd, show: showFullScreenAd }, adGroupIdFor: adGroupResolver(() => api.ads.placements('toss')) }),
    share: createTossShare({ getTossShareLink, share }),
    haptics: createTossHaptics({ generateHapticFeedback }),
    storage,
  });
  return { platform, api, client };
}

export const tossRuntime = createTossRuntime();
export const tossPlatform = tossRuntime.platform;
