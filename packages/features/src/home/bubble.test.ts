import { describe, expect, it } from 'vitest';
import { mascotBubble } from './bubble';

describe('더기 말풍선', () => {
  it('출석 전에는 출석으로 이끈다', () => {
    expect(mascotBubble({ attendedToday: false, adsWatched: 0, adCap: 10, quizDone: false }).action).toBe('attend');
  });
  it('출석 뒤에는 광고, 광고를 다 보면 퀴즈, 퀴즈까지 하면 남은 할 일로', () => {
    expect(mascotBubble({ attendedToday: true, adsWatched: 3, adCap: 10, quizDone: false })).toEqual({ message: '광고 하나 보면 먹이가 10개 생겨요', action: 'watchAd' });
    expect(mascotBubble({ attendedToday: true, adsWatched: 10, adCap: 10, quizDone: false }).action).toBe('quiz');
    expect(mascotBubble({ attendedToday: true, adsWatched: 10, adCap: 10, quizDone: true, tasksLeft: 1 })).toEqual({ message: '오늘 할 일 1개 남았어요', action: 'today' });
  });
  it('목표 상품: 미션 하나로 채워지면 그 미션, 아니면 몇 %가 모이는지', () => {
    const base = { attendedToday: true, adsWatched: 0, adCap: 10, quizDone: true, goalOffer: '펫보험 견적' };
    expect(mascotBubble(base).message).toBe('펫보험 견적 하나면 목표까지 바로 모여요');
    expect(mascotBubble({ ...base, goalPercent: 52 })).toEqual({ message: '펫보험 견적 하면 목표의 52%가 모여요', action: 'goalOffer' });
  });
  it('광고를 낼 수 없으면 광고를 권하지 않는다', () => {
    expect(mascotBubble({ attendedToday: true, adsWatched: 0, adCap: 10, quizDone: false, adsAvailable: false })).toEqual({ message: '오늘의 퀴즈를 맞히면 먹이를 받아요', action: 'quiz' });
    expect(mascotBubble({ attendedToday: true, adsWatched: 0, adCap: 10, quizDone: true, adsAvailable: false }).action).toBe('feed');
  });
});
