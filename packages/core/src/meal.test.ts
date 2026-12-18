import { describe, expect, it } from 'vitest';
import { fedAmounts, fedCompareLabel, mealStatusLabel, type Meal } from './index';

// Flutter: app/test/features/pet/meal_test.dart, fed_compare_test.dart
const none = new Set<Meal>();
const day = (h: number, m = 0) => new Date(2026, 11, 9, h, m);

describe('밥 시간 배지', () => {
  it('밥 시간 안이면 지금 끼니를 보인다', () => {
    expect(mealStatusLabel(none, day(8))).toBe('지금 아침밥 시간');
    expect(mealStatusLabel(new Set<Meal>(['breakfast']), day(8))).toBe('아침밥 먹었어요');
  });

  it('밥 시간 밖이면 다음 끼니까지 남은 시간을 보인다', () => {
    expect(mealStatusLabel(none, day(6))).toBe('아침까지 1시간');
    expect(mealStatusLabel(none, day(14, 30))).toBe('저녁까지 4시간');
    expect(mealStatusLabel(none, day(10, 40))).toBe('점심까지 20분');
  });

  it('저녁 밥 시간이 끝나면 내일 아침을 보인다', () => {
    expect(mealStatusLabel(none, day(21))).toBe('내일 아침 7시');
    expect(mealStatusLabel(none, day(23, 59))).toBe('내일 아침 7시');
  });
});

describe('먹인 양', () => {
  const now = new Date(2026, 11, 18, 10);

  it('오늘 먹인 양과 어제 먹인 양은 마지막으로 먹인 날로 가른다', () => {
    expect(fedAmounts({ lastFedAt: new Date(2026, 11, 18, 8), fedToday: 5, fedDayBefore: 90 }, now)).toEqual({ today: 5, yesterday: 90 });
    expect(fedAmounts({ lastFedAt: new Date(2026, 11, 17, 21), fedToday: 40, fedDayBefore: 0 }, now)).toEqual({ today: 0, yesterday: 40 });
    expect(fedAmounts({ lastFedAt: new Date(2026, 11, 14, 21), fedToday: 40, fedDayBefore: 0 }, now)).toEqual({ today: 0, yesterday: 0 });
  });

  it('어제보다 한 줄은 적게 먹은 날을 탓하지 않는다', () => {
    expect(fedCompareLabel(12, 10)).toBe('어제보다 2개 더');
    expect(fedCompareLabel(10, 10)).toBe('어제만큼 먹었어요');
    expect(fedCompareLabel(3, 98)).toBe('어제는 98개');
    expect(fedCompareLabel(4, 0)).toBe('어제보다 4개 더');
    expect(fedCompareLabel(0, 0)).toBe('오늘 첫 먹이를 기다려요');
  });
});
