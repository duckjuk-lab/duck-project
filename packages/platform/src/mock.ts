import type { Capabilities, Channel, Platform } from './types';

/**
 * 가짜 구현. 실제 SDK 없이 화면을 만들고 테스트할 때 쓴다.
 * 광고는 늘 끝까지 본 것으로, 저장소는 메모리에.
 */
export function createMockPlatform(overrides: Partial<Platform> & { channel?: Channel; capabilities?: Partial<Capabilities> } = {}): Platform {
  const memory = new Map<string, string>();
  const channel = overrides.channel ?? 'toss';
  const capabilities: Capabilities = {
    offerwall: channel === 'app',
    steps: channel === 'app',
    localNotifications: channel === 'app',
    storeReview: channel === 'app',
    hostNavigationBar: channel === 'toss',
    floatingTabBar: channel === 'toss',
    externalLinks: channel === 'app',
    signInMethods: channel === 'toss' ? ['toss'] : ['kakao', 'google', 'apple'],
    ...overrides.capabilities,
  };
  let adCount = 0;

  return {
    appVersion: '0.0.0',
    auth: {
      async signIn() {},
      async signOut() {},
    },
    ads: {
      async showRewarded(placement) {
        adCount += 1;
        return { rewarded: true, token: `mock:${placement}:${adCount}` };
      },
      async isAvailable() {
        return true;
      },
    },
    offerwall: {
      async open() {},
    },
    share: {
      async invite() {},
    },
    notify: {
      async requestPermission() {
        return true;
      },
    },
    device: {
      async todaySteps() {
        return capabilities.steps ? 3240 : null;
      },
    },
    haptics: {
      light() {},
    },
    analytics: {
      track() {},
    },
    storage: {
      async getItem(key) {
        return memory.get(key) ?? null;
      },
      async setItem(key, value) {
        memory.set(key, value);
      },
      async removeItem(key) {
        memory.delete(key);
      },
    },
    ...overrides,
    channel,
    capabilities,
  };
}
