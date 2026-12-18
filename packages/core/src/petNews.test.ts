import { describe, expect, it } from 'vitest';
import { emptyPetNewsLog, petNewsCandidates, pickPetNews, recordPetNews, type PetNewsInput } from './petNews';

// 2026-12-18 (금) 낮 12시 반: 점심 시간
const now = new Date(2026, 11, 18, 12, 30);
const base: PetNewsInput = {
  now,
  species: 'dog',
  totalFed: 10,
  fedToday: 0,
  adoptedAt: new Date(2026, 11, 10),
  lastFedAt: new Date(2026, 11, 18, 11),
  mealsToday: new Set(),
  streak: 3,
  tasksDone: 1,
  boxOpened: false,
};

describe('펫 소식', () => {
  it('맞는 상황 문구가 일상보다 먼저, 끝에 종 울음소리', () => {
    const c = petNewsCandidates(base);
    expect(c[0]).toBe('배가 빵빵해요 멍!');
    expect(c).toHaveLength(1 + 8);
  });

  it('오늘 단계가 오르면 가장 먼저 알린다', () => {
    expect(petNewsCandidates({ ...base, totalFed: 405, fedToday: 10 })[0]).toBe('저 한 단계 컸어요! 멍!');
  });

  it('오래 안 왔으면 기다렸다고 한다 (벌 대신)', () => {
    expect(petNewsCandidates({ ...base, lastFedAt: new Date(2026, 11, 14) })).toContain('오래 기다렸어요. 보고 싶었어요 멍!');
  });

  it('지금 문구가 아직 맞으면 그대로, 아니면 오늘 안 보여 준 것', () => {
    const c = ['가 멍!', '나 멍!'];
    const log = recordPetNews(emptyPetNewsLog, '가 멍!', now);
    expect(pickPetNews(c, log, now)).toBe('가 멍!');
    expect(pickPetNews(['나 멍!', '다 멍!'], { ...log, current: '없어진 말' }, now)).toBe('나 멍!');
    expect(pickPetNews(['가 멍!', '나 멍!'], { ...log, current: '없어진 말' }, now)).toBe('나 멍!');
  });

  it('날이 바뀌면 다시 센다', () => {
    const log = recordPetNews(emptyPetNewsLog, '가 멍!', now);
    expect(pickPetNews(['가 멍!'], { ...log, current: null }, new Date(2026, 11, 19, 9))).toBe('가 멍!');
  });
});
