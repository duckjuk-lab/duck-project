import { describe, expect, it } from 'vitest';
import {
  allAgreed,
  agreeAgeByBirthYear,
  birthYearChoices,
  formatNumber,
  josa,
  josaRo,
  koreanDays,
  maybeMinor,
  requiredAgreed,
  termsItems,
  termsStep,
  toggleAllTerms,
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
    let agreed: Set<TermsItem> = toggleAllTerms(new Set());
    expect(requiredAgreed(agreed)).toBe(false);
    expect(toggleTerm(agreed, 'age').has('age')).toBe(false);
    agreed = agreeAgeByBirthYear(agreed, 2000, now);
    expect(requiredAgreed(agreed)).toBe(true);
    expect(agreeAgeByBirthYear(agreed, 2012, now).has('age')).toBe(false);
  });

  it('모두 동의는 선택까지 켜고, 다시 누르면 출생연도 확인만 남긴다', () => {
    const on = agreeAgeByBirthYear(toggleAllTerms(new Set()), 2000, now);
    expect(on.size).toBe(termsItems.length);
    expect(allAgreed(on)).toBe(true);
    expect([...toggleAllTerms(on)]).toEqual(['age']);
  });

  it('남은 일을 필수 동의 → 출생연도 → 나이 확인 순서로 알려 준다', () => {
    const terms = toggleAllTerms(new Set());
    expect(termsStep(new Set(), null)).toBe('terms');
    expect(termsStep(new Set<TermsItem>(['adPersonalization', 'benefitPush']), 2000)).toBe('terms');
    expect(termsStep(terms, null)).toBe('birthYear');
    expect(termsStep(agreeAgeByBirthYear(terms, 2012, now), 2012)).toBe('tooYoung');
    expect(termsStep(agreeAgeByBirthYear(terms, 2000, now), 2000)).toBe('ready');
  });

  it('선택 하나를 끄면 모두 동의가 풀리지만 다음으로는 갈 수 있다. 다시 누르면 나머지를 채운다', () => {
    const some = toggleTerm(agreeAgeByBirthYear(toggleAllTerms(new Set()), 2000, now), 'benefitPush');
    expect(allAgreed(some)).toBe(false);
    expect(requiredAgreed(some)).toBe(true);
    expect(allAgreed(toggleAllTerms(some))).toBe(true);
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
