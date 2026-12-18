import { describe, expect, it } from 'vitest';
import {
  affectionLevel,
  affectionPlaysLeft,
  applyVerdict,
  canRetryQuiz,
  decodeQuizDay,
  emptyQuizDay,
  encodeQuizDay,
  mealsFedToday,
  quizDone,
  quizShowsAnswer,
  quizStorageKey,
  retryQuiz,
  revealQuiz,
} from './index';

describe('퀴즈 하루 상태', () => {
  const wrong = { correct: false, attempts: 1, answerIndex: null, explanation: null };
  const answer = { correct: true, attempts: 1, answerIndex: 1, explanation: '풀이' };

  it('맞히면 정답이 보이고 오늘은 끝', () => {
    const s = applyVerdict(emptyQuizDay, 1, answer);
    expect(quizShowsAnswer(s)).toBe(true);
    expect(quizDone(s)).toBe(true);
    expect(canRetryQuiz(s)).toBe(false);
  });

  it('한 번 틀리면 다시 풀거나 정답을 볼 수 있다', () => {
    const s = applyVerdict(emptyQuizDay, 0, wrong);
    expect(quizShowsAnswer(s)).toBe(false);
    expect(quizDone(s)).toBe(false);
    expect(canRetryQuiz(s)).toBe(true);
    const again = retryQuiz(s);
    expect(again.selected).toBeNull();
    expect(canRetryQuiz(retryQuiz(applyVerdict(again, 2, { correct: false, attempts: 2, answerIndex: 1, explanation: 'x' })))).toBe(false);
    expect(quizDone(revealQuiz(s, { answerIndex: 1, explanation: 'x' }))).toBe(true);
  });

  it('기기에는 날짜별 키로 둔다', () => {
    expect(quizStorageKey('daily', new Date(2026, 11, 8))).toBe('quiz.daily.2026-12-08');
    const s = applyVerdict(emptyQuizDay, 1, answer);
    expect(decodeQuizDay(encodeQuizDay(s))).toEqual(s);
    expect(decodeQuizDay('깨진 값')).toEqual(emptyQuizDay);
  });
});

describe('애정도', () => {
  it('레벨과 다음 레벨까지', () => {
    expect(affectionLevel(0)).toMatchObject({ level: 1, title: '낯가림', toNext: 10 });
    expect(affectionLevel(18)).toMatchObject({ level: 2, title: '친구', toNext: 12 });
    expect(affectionLevel(150)).toMatchObject({ level: 5, maxLevel: true, progress: 1, toNext: 0 });
  });

  it('놀아주기는 하루 5번, 날이 바뀌면 다시', () => {
    const now = new Date(2026, 11, 18, 12);
    expect(affectionPlaysLeft({ points: 3, playsToday: 3, playedOn: new Date(2026, 11, 18) }, now)).toBe(2);
    expect(affectionPlaysLeft({ points: 3, playsToday: 5, playedOn: new Date(2026, 11, 17) }, now)).toBe(5);
  });
});

describe('밥 시간', () => {
  it('오늘 밥 시간 안에 준 먹이만 끼니로 센다', () => {
    const now = new Date(2026, 11, 18, 20);
    const fed = mealsFedToday([new Date(2026, 11, 18, 8), new Date(2026, 11, 18, 15), new Date(2026, 11, 17, 12)], now);
    expect([...fed]).toEqual(['breakfast']);
  });
});
