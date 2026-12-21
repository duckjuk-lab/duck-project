import { createApi, createApiClient, type Api, type SessionStorage } from '@dukbune/api';
import { createMockPlatform, type Platform } from '@dukbune/platform';

/** 브라우저 저장소. 계정마다 이름을 나눠, 한 폰에서 테스트 계정을 바꿔도 상자·목표 기록이 섞이지 않게 한다 */
export function browserStorage(prefix: string): SessionStorage {
  return {
    getItem: async (key) => window.localStorage.getItem(`${prefix}:${key}`),
    setItem: async (key, value) => window.localStorage.setItem(`${prefix}:${key}`, value),
    removeItem: async (key) => window.localStorage.removeItem(`${prefix}:${key}`),
  };
}

export const client = createApiClient({
  supabaseUrl: import.meta.env.VITE_SUPABASE_URL as string,
  supabaseKey: import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY as string,
  storage: browserStorage('dukbune-auth'),
});

/** 이 기기에서만 로그아웃한다 (다른 폰에서 쓰던 같은 테스트 계정은 그대로) */
export const signOut = async () => {
  await client.auth.signOut({ scope: 'local' });
};

const realApi = createApi(client);
export const api: Api = {
  ...realApi,
  profile: {
    ...realApi.profile,
    // 탈퇴하면 계정이 서버에서 사라진다. 남은 세션을 지워 로그인 화면으로 돌아간다
    withdraw: async (reason) => {
      const r = await realApi.profile.withdraw(reason);
      await signOut().catch(() => undefined);
      return r;
    },
  },
};

/** 토스 채널 그대로, 광고만 가짜. 닫았을 때도 볼 수 있게 끝까지 봤는지 묻는다. 먹이는 서버가 실제로 준다 */
export const livePlatform = (userId: string): Platform =>
  createMockPlatform({
    channel: 'toss',
    appVersion: '테스트',
    auth: { signIn: async () => undefined, signOut },
    ads: {
      isAvailable: async () => true,
      showRewarded: async (placement) =>
        window.confirm('광고 자리예요 (테스트).\n확인: 끝까지 봤어요 · 취소: 중간에 닫았어요')
          ? { rewarded: true, token: `web-test:${placement}:${window.crypto.randomUUID()}` }
          : { rewarded: false, reason: 'closed_early' },
    },
    storage: browserStorage(`dukbune:${userId}`),
  });
