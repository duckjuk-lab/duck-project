import { describe, expect, it } from 'vitest';
import { createMockPlatform } from './index';

describe('createMockPlatform', () => {
  it('토스 채널은 오퍼월·만보기를 끈다', () => {
    const p = createMockPlatform({ channel: 'toss' });
    expect(p.capabilities.offerwall).toBe(false);
    expect(p.capabilities.steps).toBe(false);
    expect(p.capabilities.signInMethods).toEqual(['toss']);
  });

  it('독립 앱 채널은 오퍼월·만보기를 켠다', () => {
    const p = createMockPlatform({ channel: 'app' });
    expect(p.capabilities.offerwall).toBe(true);
    expect(p.capabilities.steps).toBe(true);
  });

  it('보상형 광고는 끝까지 본 것으로 토큰을 준다', async () => {
    const p = createMockPlatform();
    const result = await p.ads.showRewarded('roulette_extra');
    expect(result.rewarded).toBe(true);
    expect(result.token).toMatch(/^mock:roulette_extra:/);
  });

  it('저장소는 비동기로 읽고 쓴다', async () => {
    const p = createMockPlatform();
    await p.storage.setItem('k', 'v');
    expect(await p.storage.getItem('k')).toBe('v');
    await p.storage.removeItem('k');
    expect(await p.storage.getItem('k')).toBeNull();
  });
});
