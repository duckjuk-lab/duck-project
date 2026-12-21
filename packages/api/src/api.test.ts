import { describe, expect, it } from 'vitest';
import { ApiError, ledgerTitle, resolveFlags, unwrap, walletFromRows } from './index';

describe('지갑', () => {
  const now = new Date(2026, 11, 17, 10);

  it('서버 지갑의 이번 달 합계는 이번 달 줄을 따로 읽어 센다', () => {
    // Flutter: point_summary_test.dart
    const snap = walletFromRows({ wallets: [], ledger: [], month: [{ delta: 5 }, { delta: 3000 }, { delta: -4700 }], now });
    expect([snap.monthEarned, snap.monthSpent]).toEqual([3005, 4700]);
  });

  it('어제 먹인 양은 어제 기록을 다 읽었을 때만 센다', () => {
    const feed = (d: Date, n: number) => ({ currency: 'care', delta: -n, source: 'feed', created_at: d.toISOString() });
    const ledger = [feed(new Date(2026, 11, 17, 8), 2), feed(new Date(2026, 11, 16, 20), 5), feed(new Date(2026, 11, 16, 7), 1)];
    const read = (limit?: number, rows = ledger) => walletFromRows({ wallets: [], ledger: rows, month: [], now, limit });
    expect(read()).toMatchObject({ fedToday: 2, fedYesterday: 6 });
    expect(read(3).fedYesterday).toBeNull();
    expect(read(4, [...ledger, feed(new Date(2026, 11, 15, 7), 9)]).fedYesterday).toBe(6);
  });

  it('잔액은 통화별, 오늘 적립은 오늘 0시 이후 양수만', () => {
    const iso = (d: Date) => d.toISOString();
    const snap = walletFromRows({
      wallets: [
        { currency: 'point', balance: 120 },
        { currency: 'care', balance: 40 },
      ],
      ledger: [
        { currency: 'point', delta: 3, source: 'attendance', created_at: iso(new Date(2026, 11, 17, 8)) },
        { currency: 'point', delta: -50, source: 'redemption', created_at: iso(new Date(2026, 11, 17, 9)) },
        { currency: 'point', delta: 7, source: 'mission', created_at: iso(new Date(2026, 11, 16, 23)) },
        { currency: 'care', delta: 10, source: 'mission', created_at: iso(new Date(2026, 11, 17, 9)) },
      ],
      month: [],
      now,
    });
    expect([snap.points, snap.food, snap.pointsToday, snap.foodToday]).toEqual([120, 40, 3, 10]);
    expect(snap.history.map((h) => h.title)).toEqual(['교환', '출석', '미션 보상']);
  });

  it('모르는 원장 source 는 포인트 변동', () => {
    expect(ledgerTitle('redemption_refund')).toBe('교환 취소');
    expect(ledgerTitle('???')).toBe('포인트 변동');
  });
});

describe('unwrap', () => {
  it('오류면 ApiError 로 던진다', () => {
    expect(() => unwrap({ data: null, error: { message: 'daily limit', code: 'P0001' } })).toThrow(ApiError);
    expect(unwrap({ data: [1], error: null })).toEqual([1]);
  });
});

describe('기능 스위치', () => {
  it('채널 줄이 있으면 그 값, 없으면 all 줄', () => {
    const rows = [
      { key: 'offerwall', channel: 'all', enabled: false },
      { key: 'offerwall', channel: 'app', enabled: true },
      { key: 'rewards', channel: 'all', enabled: true },
      { key: 'rewards', channel: 'toss', enabled: false },
    ];
    expect(resolveFlags(rows, 'toss')).toEqual({ offerwall: false, rewards: false });
    expect(resolveFlags(rows, 'app')).toEqual({ offerwall: true, rewards: true });
  });
});

describe('seoulDay', () => {
  it('UTC 15시 이후는 한국 다음 날이다', async () => {
    const { seoulDay } = await import('./api');
    expect(seoulDay(new Date('2026-12-18T14:59:00Z'))).toBe('2026-12-18');
    expect(seoulDay(new Date('2026-12-18T15:00:00Z'))).toBe('2026-12-19');
  });
});
