import { describe, expect, it } from 'vitest';
import { createMockApi } from './mock';

describe('가짜 API', () => {
  it('출석은 하루 한 번, 다음 날이면 연속이 이어진다', async () => {
    let now = new Date(2026, 11, 18, 9);
    const api = createMockApi({ clock: () => now });
    expect((await api.attendance.checkIn()).streak).toBe(1);
    expect((await api.attendance.checkIn()).streak).toBe(1);
    now = new Date(2026, 11, 19, 9);
    expect((await api.attendance.checkIn()).streak).toBe(2);
    const wallet = await api.wallet.snapshot();
    expect(wallet.points).toBe(2);
    expect(wallet.food).toBe(10);
  });

  it('광고는 같은 요청을 다시 보내도 한 번만 주고, 하루 한도를 넘지 않는다', async () => {
    const api = createMockApi();
    const first = await api.ads.claim({ channel: 'toss', placement: 'roulette_extra', requestId: 'r1' });
    expect(await api.ads.claim({ channel: 'toss', placement: 'roulette_extra', requestId: 'r1' })).toEqual(first);
    await expect(api.ads.claim({ channel: 'toss', placement: 'roulette_extra', requestId: 'r2' })).rejects.toMatchObject({ code: 'limit_reached' });
  });

  it('먹이가 모자라면 주지 못한다', async () => {
    const api = createMockApi({ onboarded: true });
    await expect(api.pet.feed(1, 'f1')).rejects.toMatchObject({ code: 'insufficient_balance' });
    await api.ads.claim({ channel: 'toss', placement: 'home_mission', requestId: 'a1' });
    expect(await api.pet.feed(4, 'f2')).toBe(6);
    expect((await api.pet.current())?.totalFed).toBe(5);
  });

  it('필수 약관에 동의하면 온보딩을 마친 회원이다', async () => {
    const api = createMockApi();
    expect(await api.consents.hasRequired()).toBe(false);
    await api.consents.save(new Set(['age', 'service', 'privacy']));
    expect(await api.consents.hasRequired()).toBe(true);
  });
});
