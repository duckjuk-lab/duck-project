/**
 * 밥 시간 (기획서 3-5). Flutter: features/pet/application/pet.dart (Meal)
 * 구간 안에 먹이를 1개 이상 주면 "먹었어요". 시간은 회의에서 바뀔 수 있어 여기 한 곳에만 둔다.
 */
import { calendarDaysBetween } from './day';

export type Meal = 'breakfast' | 'lunch' | 'dinner';

export const meals: readonly { id: Meal; label: string; startHour: number; endHour: number }[] = [
  { id: 'breakfast', label: '아침', startHour: 7, endHour: 10 },
  { id: 'lunch', label: '점심', startHour: 11, endHour: 14 },
  { id: 'dinner', label: '저녁', startHour: 18, endHour: 21 },
];

const breakfast = meals[0]!;

/** 지금이 밥 시간이면 그 끼니 */
export function mealAt(t: Date) {
  return meals.find((m) => t.getHours() >= m.startHour && t.getHours() < m.endHour) ?? null;
}

/** 아직 시작하지 않은 다음 끼니 (오늘 안에서) */
export function nextMeal(t: Date) {
  return meals.find((m) => t.getHours() < m.startHour) ?? null;
}

/** 밥 시간 안의 배지: `지금 아침밥 시간` / `아침밥 먹었어요`. 밥 시간 밖이면 null */
export function mealBadge(mealsToday: ReadonlySet<Meal>, now: Date): string | null {
  const meal = mealAt(now);
  if (!meal) return null;
  return mealsToday.has(meal.id) ? `${meal.label}밥 먹었어요` : `지금 ${meal.label}밥 시간`;
}

/** 다음 밥 시간까지: `점심까지 2시간`. 오늘 남은 끼니가 없으면 `내일 아침 7시` */
export function nextMealLabel(now: Date): string {
  const next = nextMeal(now);
  if (!next) return `내일 ${breakfast.label} ${breakfast.startHour}시`;
  const start = new Date(now.getFullYear(), now.getMonth(), now.getDate(), next.startHour);
  const leftMinutes = Math.floor((start.getTime() - now.getTime()) / 60_000);
  const text = leftMinutes < 60 ? `${leftMinutes}분` : `${Math.ceil(leftMinutes / 60)}시간`;
  return `${next.label}까지 ${text}`;
}

/** 홈 펫 카드 밥 시간 배지: 밥 시간 안이면 mealBadge, 밖이면 다음 밥 시간까지 */
export function mealStatusLabel(mealsToday: ReadonlySet<Meal>, now: Date): string {
  return mealBadge(mealsToday, now) ?? nextMealLabel(now);
}

/** 마지막으로 먹인 날 기준으로 오늘·어제 먹인 양을 가른다 */
export function fedAmounts(input: { lastFedAt: Date | null; fedToday: number; fedDayBefore: number }, now: Date) {
  const gap = input.lastFedAt ? calendarDaysBetween(input.lastFedAt, now) : null;
  if (gap === 0) return { today: input.fedToday, yesterday: input.fedDayBefore };
  if (gap === 1) return { today: 0, yesterday: input.fedToday };
  return { today: 0, yesterday: 0 };
}

/** 목표 카드 "어제보다" 한 줄. 적게 먹은 날을 탓하지 않고 어제 양만 알려 준다 */
export function fedCompareLabel(today: number, yesterday: number): string {
  if (today === 0 && yesterday === 0) return '오늘 첫 먹이를 기다려요';
  if (today > yesterday) return `어제보다 ${today - yesterday}개 더`;
  if (today === yesterday) return '어제만큼 먹었어요';
  return `어제는 ${yesterday}개`;
}

/** 오늘 먹이를 준 시각들로 먹은 끼니를 정한다 (밥 시간 안에 1개 이상) */
export function mealsFedToday(feedTimes: readonly Date[], now: Date): Set<Meal> {
  const out = new Set<Meal>();
  for (const t of feedTimes) {
    if (calendarDaysBetween(t, now) !== 0) continue;
    const m = mealAt(t);
    if (m) out.add(m.id);
  }
  return out;
}
