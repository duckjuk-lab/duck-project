import { describe, expect, it } from 'vitest';
import { createMockApi } from './mock';

describe('가짜 API', () => {
  it('출석은 하루 한 번, 다음 날이면 연속이 이어진다', async () => {
    let now = new Date(2026, 11, 18, 9);
    const api = createMockApi({ clock: () => now });
    expect((await api.attendance.checkIn()).streak).toBe(1);
    await expect(api.attendance.checkIn()).rejects.toMatchObject({ message: 'already_checked_in', code: 'P0001' });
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
    await expect(api.ads.claim({ channel: 'toss', placement: 'roulette_extra', requestId: 'r2' })).rejects.toMatchObject({ message: 'limit_reached', code: 'P0001' });
  });

  it('먹이가 모자라면 주지 못한다', async () => {
    const api = createMockApi({ onboarded: true });
    await expect(api.pet.feed(1, 'f1')).rejects.toMatchObject({ message: 'insufficient_balance', code: 'P0001' });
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

  it('퀴즈는 기회 2번, 맞히면 1P·먹이 5개', async () => {
    const api = createMockApi();
    const q = await api.quiz.today('daily');
    expect(q).not.toHaveProperty('answerIndex');
    expect(await api.quiz.submit('daily', 0)).toMatchObject({ correct: false, attempts: 1, answerIndex: null });
    expect(await api.quiz.submit('daily', 1)).toMatchObject({ correct: true, answerIndex: 1 });
    await expect(api.quiz.submit('daily', 1)).rejects.toMatchObject({ message: 'already_answered', code: 'P0001' });
    expect((await api.wallet.snapshot()).points).toBe(1);
  });

  it('7일째 출석이면 상자 포인트가 더 들어온다', async () => {
    let day = 1;
    const api = createMockApi({ clock: () => new Date(2026, 11, day, 9) });
    for (; day <= 7; day++) await api.attendance.checkIn();
    expect((await api.wallet.snapshot()).points).toBe(7 + 5);
  });

  it('놀아주기는 하루 5번', async () => {
    const api = createMockApi();
    for (let i = 0; i < 5; i++) await api.pet.play();
    expect((await api.pet.affection()).points).toBe(5);
    await expect(api.pet.play()).rejects.toMatchObject({ message: 'no_plays_left', code: 'P0001' });
  });

  it('문의는 하루 10번, 내용은 5자 이상', async () => {
    const api = createMockApi();
    await expect(api.support.send('etc', '짧아')).rejects.toMatchObject({ message: 'invalid_body' });
    for (let i = 0; i < 10; i++) await api.support.send('points', '포인트가 안 들어와요');
    await expect(api.support.send('points', '포인트가 안 들어와요')).rejects.toMatchObject({ message: 'too_many_inquiries' });
  });

  it('탈퇴하면 포인트·펫·동의가 사라진다', async () => {
    const api = createMockApi({ onboarded: true });
    await api.attendance.checkIn();
    await api.profile.withdraw('etc');
    expect((await api.wallet.snapshot()).points).toBe(0);
    expect(await api.pet.current()).toBeNull();
    expect(await api.consents.hasRequired()).toBe(false);
  });
});
