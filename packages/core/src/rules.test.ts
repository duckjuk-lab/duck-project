import { describe, expect, it } from 'vitest';
import {
  addBusinessDays,
  adBonusOdds,
  badgesMet,
  couponDaysLeft,
  defaultPushPrefs,
  defaultRouletteOdds,
  isExpired,
  isExpiringSoon,
  keptInbox,
  monthTotals,
  notificationSummary,
  pickByOdds,
  rouletteOddsFromRows,
  sortByExpiry,
  togglePush,
  withLockedPush,
} from './index';

describe('확률표', () => {
  // Flutter: roulette_test.dart
  const expected = (odds: readonly { points: number; percent: number }[]) => odds.reduce((s, o) => s + (o.points * o.percent) / 100, 0);

  it('기대값은 약 2P, 합은 100%', () => {
    expect(expected(adBonusOdds)).toBeCloseTo(2, 1);
    expect(expected(defaultRouletteOdds)).toBeCloseTo(2, 0);
    expect(adBonusOdds.reduce((s, o) => s + o.percent, 0)).toBe(100);
    expect(defaultRouletteOdds.reduce((s, o) => s + o.percent, 0)).toBe(100);
  });

  it('뽑기는 확률 구간대로', () => {
    expect(pickByOdds(defaultRouletteOdds, 0)).toBe(1);
    expect(pickByOdds(defaultRouletteOdds, 62)).toBe(1);
    expect(pickByOdds(defaultRouletteOdds, 63)).toBe(2);
    expect(pickByOdds(defaultRouletteOdds, 99)).toBe(50);
  });

  it('서버 예약 표에서 지금 확률과 다음 변경을 고른다', () => {
    const now = new Date('2026-12-18T00:00:00Z');
    const a = [{ points: 1, percent: 100 }];
    const b = [{ points: 2, percent: 100 }];
    const c = [{ points: 3, percent: 100 }];
    const state = rouletteOddsFromRows(
      [
        { effective_from: '2026-12-20T00:00:00Z', odds: c },
        { effective_from: '2026-12-01T00:00:00Z', odds: a },
        { effective_from: '2026-12-10T00:00:00Z', odds: b },
      ],
      now,
    );
    expect(state.odds).toBe(b);
    expect(state.upcoming?.odds).toBe(c);
    expect(rouletteOddsFromRows([], now).odds).toBe(defaultRouletteOdds);
  });
});

describe('기프티콘', () => {
  // Flutter: redemption_expiry_test.dart
  const now = new Date(2026, 11, 9, 10);
  const coupon = (until: Date, used = false) => ({ validUntil: until, used });

  it('7일 안에 만료되는 안 쓴 기프티콘만 곧 만료로 본다', () => {
    expect(couponDaysLeft(coupon(new Date(2026, 11, 9, 23)), now)).toBe(0);
    expect(isExpiringSoon(coupon(new Date(2026, 11, 16)), now)).toBe(true);
    expect(isExpiringSoon(coupon(new Date(2026, 11, 17)), now)).toBe(false);
    expect(isExpiringSoon(coupon(new Date(2026, 11, 8)), now)).toBe(false);
    expect(isExpired(coupon(new Date(2026, 11, 8)), now)).toBe(true);
    expect(isExpiringSoon(coupon(new Date(2026, 11, 10), true), now)).toBe(false);
  });

  it('만료가 가까운 것부터 정렬한다', () => {
    const sorted = sortByExpiry([
      { id: 'late', ...coupon(new Date(2027, 0, 1)) },
      { id: 'soon', ...coupon(new Date(2026, 11, 11)) },
    ]);
    expect(sorted.map((c) => c.id)).toEqual(['soon', 'late']);
  });

  it('발송 기한은 주말을 빼고 3영업일', () => {
    // 2026-12-18 은 금요일 → 월·화·수
    expect(addBusinessDays(new Date(2026, 11, 18, 15), 3)).toEqual(new Date(2026, 11, 23));
  });
});

describe('포인트 내역', () => {
  // Flutter: point_summary_test.dart
  it('이번 달 적립·사용 합계는 이번 달 줄만 센다', () => {
    const now = new Date(2026, 11, 17, 10);
    expect(
      monthTotals(
        [
          { at: new Date(2026, 11, 1), title: '출석', points: 1 },
          { at: new Date(2026, 11, 16), title: '충전소', points: 3000 },
          { at: new Date(2026, 11, 10), title: '교환', points: -4700 },
          { at: new Date(2026, 10, 30), title: '출석', points: 1 },
          { at: new Date(2025, 11, 5), title: '출석', points: 1 },
        ],
        now,
      ),
    ).toEqual({ earned: 3001, spent: 4700 });
  });
});

describe('알림', () => {
  it('보관 90일 안의 알림만 최근 것부터', () => {
    const now = new Date(2026, 11, 18);
    const item = (daysAgo: number) => ({ kind: 'pet' as const, title: `${daysAgo}`, body: '', at: new Date(2026, 11, 18 - daysAgo) });
    expect(keptInbox([item(3), item(89), item(1), item(90)], now).map((i) => i.title)).toEqual(['1', '3', '89']);
  });

  it('끌 수 없는 알림 3종은 늘 켜져 있다', () => {
    const prefs = defaultPushPrefs(false);
    expect(prefs.has('benefit')).toBe(false);
    expect(prefs.has('mealLunch')).toBe(false);
    expect(togglePush(prefs, 'giftArrived').has('giftArrived')).toBe(true);
    expect(togglePush(prefs, 'streak').has('streak')).toBe(false);
    expect([...withLockedPush([])].sort()).toEqual(['giftArrived', 'giftExpiry', 'pointExpiry']);
    expect(defaultPushPrefs(true).has('benefit')).toBe(true);
    expect(notificationSummary(0)).toBe('모두 꺼짐');
  });
});

describe('배지', () => {
  // Flutter: badges_test.dart
  it('기록마다 맞는 배지를 준다', () => {
    const met = badgesMet({ streak: 7, attendedToday: true, petStage: 3, petGrown: false, affectionLevel: 2, quizSeriesDone: false, hasCoupon: true });
    expect([...met].sort()).toEqual(['firstAttend', 'firstGift', 'growing', 'week']);
  });
});
