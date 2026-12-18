import { describe, expect, it } from 'vitest';
import { expiringPoints, type PointEntry } from './wallet';

const now = new Date('2027-12-20T12:00:00+09:00');
const daysAgo = (n: number) => new Date(now.getTime() - n * 24 * 60 * 60 * 1000);
const earn = (n: number, points: number): PointEntry => ({ at: daysAgo(n), title: '출석', points });
const spend = (n: number, points: number): PointEntry => ({ at: daysAgo(n), title: '교환', points: -points });

describe('곧 사라질 포인트', () => {
  it('1년이 다 되어 가는 포인트를 30일 전부터 알린다', () => {
    const r = expiringPoints({ balance: 120, history: [earn(10, 20), earn(350, 100)], now });
    expect(r?.points).toBe(100);
    expect(r?.on.getTime()).toBe(daysAgo(350).getTime() + 365 * 24 * 60 * 60 * 1000);
  });

  it('오래된 포인트부터 썼으면 남은 잔액은 최근 것이라 사라질 게 없다', () => {
    expect(expiringPoints({ balance: 20, history: [earn(10, 20), spend(100, 100), earn(350, 100)], now })).toBeNull();
  });

  it('일부만 썼으면 남은 몫만 센다', () => {
    const r = expiringPoints({ balance: 50, history: [earn(10, 20), spend(100, 70), earn(340, 100)], now });
    expect(r?.points).toBe(30);
  });

  it('아직 30일보다 많이 남았으면 알리지 않는다', () => {
    expect(expiringPoints({ balance: 100, history: [earn(200, 100)], now })).toBeNull();
  });

  it('내역이 잘려 잔액의 출처를 모르면 모르는 몫은 세지 않는다', () => {
    const r = expiringPoints({ balance: 500, history: [earn(340, 100)], now });
    expect(r?.points).toBe(100);
  });
});
