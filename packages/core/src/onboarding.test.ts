import { describe, expect, it } from 'vitest';
import {
  agreeAgeByBirthYear,
  birthYearChoices,
  formatNumber,
  josa,
  josaRo,
  koreanDays,
  maybeMinor,
  requiredAgreed,
  toggleAllRequired,
  toggleTerm,
  tooYoungToJoin,
  type TermsItem,
} from './index';

describe('한국어', () => {
  it('받침에 따라 조사를 고른다', () => {
    expect(josa('콩떡', '가', '이')).toBe('콩떡이');
    expect(josa('인절미', '가', '이')).toBe('인절미가');
    expect(josa('두부', '를', '을')).toBe('두부를');
    expect(josa('ABC', '를', '을')).toBe('ABC를');
    expect(josaRo('서울')).toBe('서울로');
    expect(josaRo('집')).toBe('집으로');
  });

  it('날 수와 쉼표', () => {
    expect(koreanDays(3)).toBe('사흘');
    expect(koreanDays(12)).toBe('12일');
    expect(formatNumber(12480)).toBe('12,480');
    expect(formatNumber(100)).toBe('100');
  });
});

describe('나이', () => {
  // Flutter: age_test.dart
  const now = new Date(2026, 11, 18);

  it('연도만 알면 어린 쪽으로 본다', () => {
    expect(tooYoungToJoin(2012, now)).toBe(true); // 만 13~14세
    expect(tooYoungToJoin(2011, now)).toBe(false);
    expect(maybeMinor(2007, now)).toBe(true);
    expect(maybeMinor(2006, now)).toBe(false);
    expect(maybeMinor(null, now)).toBe(true);
  });

  it('고를 수 있는 해는 만 14세가 될 수 있는 해부터 1930년까지', () => {
    const years = birthYearChoices(now);
    expect(years[0]).toBe(2012);
    expect(years.at(-1)).toBe(1930);
  });
});

describe('약관', () => {
  const now = new Date(2026, 11, 18);

  it('만 14세 확인은 출생연도로만 채운다', () => {
    let agreed: Set<TermsItem> = toggleAllRequired(new Set());
    expect(requiredAgreed(agreed)).toBe(false);
    expect(toggleTerm(agreed, 'age').has('age')).toBe(false);
    agreed = agreeAgeByBirthYear(agreed, 2000, now);
    expect(requiredAgreed(agreed)).toBe(true);
    expect(agreeAgeByBirthYear(agreed, 2012, now).has('age')).toBe(false);
  });

  it('필수 모두 동의를 다시 누르면 필수만 해제한다', () => {
    const agreed = toggleTerm(toggleAllRequired(new Set()), 'benefitPush');
    const off = toggleAllRequired(agreed);
    expect([...off]).toEqual(['benefitPush']);
  });
});

describe('배부름·요청 id', () => {
  it('먹은 뒤 지난 시간으로 배부름을 정한다', async () => {
    const { hungerAt } = await import('./species');
    const now = new Date(2026, 11, 18, 12);
    expect(hungerAt(new Date(2026, 11, 18, 10), now)).toBe('full');
    expect(hungerAt(new Date(2026, 11, 18, 6), now)).toBe('peckish');
    expect(hungerAt(new Date(2026, 11, 17, 12), now)).toBe('hungry');
    expect(hungerAt(new Date(2026, 11, 15, 12), now)).toBe('waiting');
    expect(hungerAt(null, now)).toBe('hungry');
  });

  it('요청 id 는 uuid 모양이다', async () => {
    const { newRequestId } = await import('./requestId');
    expect(newRequestId()).toMatch(/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/);
  });
});
