import { describe, expect, it } from 'vitest';
import { canOpenTodayBox, earnedBoxes, goalPercentAfter, todayTasks, unopenedBoxes, type BoxSource, type Meal } from './index';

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
