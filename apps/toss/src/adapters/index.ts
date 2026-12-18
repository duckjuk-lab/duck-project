import { createMockPlatform, type Platform } from '@dukbune/platform';

/**
 * 앱인토스 어댑터. 화면은 이 객체만 보고, 토스 SDK 는 이 폴더에서만 import 한다.
 *
 * 1주차: 전부 가짜 구현. 2~3주차에 하나씩 실제로 바꾼다.
 * - auth: 토스 로그인 → Edge Function → Supabase 세션
 * - ads: loadFullScreenAd · showFullScreenAd, userEarnedReward 때만 rewarded
 * - share: 미니앱 공유 링크
 * - storage: 토스 Storage SDK
 * - analytics: 토스 콘솔 + 자체 이벤트
 */
export const tossPlatform: Platform = createMockPlatform({ channel: 'toss' });
