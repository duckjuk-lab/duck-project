import { describe, expect, it } from 'vitest';
import { boxArrivalStorageKey, boxToAnnounce, canOpenTodayBox, decodeOpenedBoxes, earnedBoxes, goalPercentAfter, missionBoxStorageKey, openedBoxes, todayTasks, unopenedBoxes, type BoxSource, type Meal } from './index';

describe('미션 상자·오늘 할 일', () => {
  const progress = { attendedToday: true, mealsToday: new Set<Meal>(['dinner', 'breakfast']), quizDone: true };

  it('상자는 출석 → 밥 시간 순서 → 퀴즈', () => {
    expect(earnedBoxes(progress)).toEqual(['attendance', 'breakfast', 'dinner', 'quiz']);
    expect(unopenedBoxes(progress, new Set<BoxSource>(['breakfast']))).toEqual(['attendance', 'dinner', 'quiz']);
  });

  it('상자 칸은 3개까지만 센다', () => {
    const boxes = todayTasks(progress, 5).find((t) => t.id === 'boxes');
    expect(boxes).toMatchObject({ done: true, current: 3, goal: 3 });
  });

  it('4칸을 다 해야 오늘 상자를 연다, 하루 한 번', () => {
    expect(canOpenTodayBox(todayTasks(progress, 3), false)).toBe(true);
    expect(canOpenTodayBox(todayTasks(progress, 2), false)).toBe(false);
    expect(canOpenTodayBox(todayTasks(progress, 3), true)).toBe(false);
  });
});

describe('목표 상품 진행', () => {
  it('내림하고 100 미만으로 둔다', () => {
    expect(goalPercentAfter({ points: 450, earn: 49, price: 1000 })).toBe(49);
    expect(goalPercentAfter({ points: 1000, earn: 0, price: 1000 })).toBe(99);
    expect(goalPercentAfter({ points: 0, earn: 0, price: 1000 })).toBe(0);
  });
});

describe('광고 없을 때·연 상자 맞추기', () => {
  const progress = { attendedToday: true, mealsToday: new Set<Meal>(['lunch']), quizDone: true };

  it('광고를 낼 수 없으면 상자 칸을 빼고 3칸', () => {
    const tasks = todayTasks(progress, 0, false);
    expect(tasks.map((t) => t.id)).toEqual(['attend', 'meal', 'quiz']);
    expect(canOpenTodayBox(tasks, false)).toBe(true);
  });

  it('기기 기록에 서버 수를 맞춘다', () => {
    const earned = earnedBoxes(progress);
    expect([...openedBoxes(earned, new Set<BoxSource>(['quiz']), 1)]).toEqual(['quiz']);
    expect([...openedBoxes(earned, new Set<BoxSource>(), 2)]).toEqual(['attendance', 'lunch']);
    expect([...openedBoxes(earned, new Set<BoxSource>(['quiz']), 2)]).toEqual(['quiz', 'attendance']);
  });

  it('기기 기록 읽기는 모르는 값·깨진 값을 버린다', () => {
    expect([...decodeOpenedBoxes('["quiz","nope"]')]).toEqual(['quiz']);
    expect(decodeOpenedBoxes('{bad').size).toBe(0);
    expect(missionBoxStorageKey(new Date(2026, 11, 9))).toBe('missionBoxes:2026-12-09');
  });
});

describe('상자 도착 알림', () => {
  it('안 연 상자 중 아직 알리지 않은 마지막 것을 한 번만', () => {
    expect(boxToAnnounce(['attendance', 'lunch'], new Set<BoxSource>())).toBe('lunch');
    expect(boxToAnnounce(['attendance', 'lunch'], new Set<BoxSource>(['lunch']))).toBe('attendance');
    expect(boxToAnnounce(['attendance'], new Set<BoxSource>(['attendance']))).toBeNull();
    expect(boxArrivalStorageKey(new Date(2026, 11, 9))).toBe('boxArrivals:2026-12-09');
  });
});
