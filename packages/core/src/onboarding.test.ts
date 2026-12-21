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

  it('필수 항목 모두 동의는 필수만 켜고 끈다. 고른 선택 항목은 그대로 둔다', () => {
    const on = toggleAllRequired(new Set<TermsItem>(['benefitPush']));
    expect(requiredAgreed(on)).toBe(true);
    expect(on.has('adPersonalization')).toBe(false);
    expect([...toggleAllRequired(on)]).toEqual(['benefitPush']);
  });

  it('필수 하나를 끄면 다음으로 갈 수 없고, 다시 누르면 채운다', () => {
    const some = toggleTerm(toggleAllRequired(new Set()), 'privacy');
    expect(requiredAgreed(some)).toBe(false);
    expect(requiredAgreed(toggleAllRequired(some))).toBe(true);
  });

  it('출생연도가 만 14세가 안 되면 나이 확인이 풀린다', () => {
    const on = toggleAllRequired(new Set());
    expect(requiredAgreed(agreeAgeByBirthYear(on, 2000, now))).toBe(true);
    expect(requiredAgreed(agreeAgeByBirthYear(on, 2013, now))).toBe(false);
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
