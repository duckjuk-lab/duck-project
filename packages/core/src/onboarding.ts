/**
 * 온보딩: 약관 동의·출생연도·함께 사는 반려동물. Flutter: features/onboarding/application/onboarding.dart, age.dart
 */

/** 청소년 보호 (확정안 #11). 청소년보호법의 청소년은 만 19세 미만 */
export const adultAge = 19;
/** 이보다 어리면 법정대리인 동의가 필요해 가입을 받지 않는다 */
export const minSignUpAge = 14;

/** 출생연도로 본 만 나이 중 가장 어린 값 (연도만으로는 생일 전후를 몰라 어린 쪽으로 본다) */
export function youngestAge(birthYear: number, now: Date): number {
  return now.getFullYear() - birthYear - 1;
}

/** 만 14세 미만일 수 있으면 true (가입을 받지 않는다) */
export function tooYoungToJoin(birthYear: number, now: Date): boolean {
  return youngestAge(birthYear, now) < minSignUpAge;
}

/** 청소년일 수 있으면 true. 모르면 청소년으로 본다 */
export function maybeMinor(birthYear: number | null, now: Date): boolean {
  return birthYear === null || youngestAge(birthYear, now) < adultAge;
}

/** 고를 수 있는 출생연도 (만 14세가 될 수 있는 해부터 1930년까지, 최근 연도 먼저) */
export function birthYearChoices(now: Date): number[] {
  const years: number[] = [];
  for (let y = now.getFullYear() - minSignUpAge; y >= 1930; y--) years.push(y);
  return years;
}

export type Guardian = 'dog' | 'cat' | 'other' | 'none';

export const guardians: readonly { id: Guardian; label: string }[] = [
  { id: 'dog', label: '강아지랑 살아요' },
  { id: 'cat', label: '고양이랑 살아요' },
  { id: 'other', label: '다른 동물이랑 살아요' },
  { id: 'none', label: '아직 없어요' },
];

export type TermsItem = 'age' | 'service' | 'privacy' | 'adPersonalization' | 'benefitPush';

export const termsItems: readonly { id: TermsItem; label: string; required: boolean; hasDetail: boolean }[] = [
  // 출생연도를 고르면 채워진다 (만 14세 이상일 때만)
  { id: 'age', label: '만 14세 이상이에요', required: true, hasDetail: false },
  { id: 'service', label: '서비스 이용약관', required: true, hasDetail: true },
  { id: 'privacy', label: '개인정보 수집과 이용', required: true, hasDetail: true },
  { id: 'adPersonalization', label: '맞춤형 광고를 위한 정보 이용', required: false, hasDetail: true },
  { id: 'benefitPush', label: '혜택 알림 받기', required: false, hasDetail: true },
];

const requiredTerms = termsItems.filter((t) => t.required).map((t) => t.id);
const termsExceptAge = termsItems.map((t) => t.id).filter((t) => t !== 'age');

export function requiredAgreed(agreed: ReadonlySet<TermsItem>): boolean {
  return requiredTerms.every((t) => agreed.has(t));
}

/** 약관 화면에서 다음으로 가기 전에 남은 일 (필수 동의 → 출생연도 → 나이 확인) */
export function termsStep(agreed: ReadonlySet<TermsItem>, birthYear: number | null): 'terms' | 'birthYear' | 'tooYoung' | 'ready' {
  if (!requiredTerms.every((t) => t === 'age' || agreed.has(t))) return 'terms';
  if (birthYear === null) return 'birthYear';
  return agreed.has('age') ? 'ready' : 'tooYoung';
}

/** 하나 켜고 끄기. 만 14세 확인은 출생연도로만 한다 */
export function toggleTerm(agreed: ReadonlySet<TermsItem>, item: TermsItem): Set<TermsItem> {
  const next = new Set(agreed);
  if (item === 'age') return next;
  if (next.has(item)) next.delete(item);
  else next.add(item);
  return next;
}

/** 선택까지 모두 동의했는지 (만 14세 확인은 출생연도로 따로) */
export function allAgreed(agreed: ReadonlySet<TermsItem>): boolean {
  return termsExceptAge.every((t) => agreed.has(t));
}

/** 필수·선택 모두 동의 / 해제 (만 14세 확인은 출생연도로 따로) */
export function toggleAllTerms(agreed: ReadonlySet<TermsItem>): Set<TermsItem> {
  const next = new Set(agreed);
  const all = allAgreed(agreed);
  for (const t of termsExceptAge) {
    if (all) next.delete(t);
    else next.add(t);
  }
  return next;
}

/** 출생연도를 고르면 만 14세 확인을 채우거나 비운다 */
export function agreeAgeByBirthYear(agreed: ReadonlySet<TermsItem>, birthYear: number, now: Date): Set<TermsItem> {
  const next = new Set(agreed);
  if (tooYoungToJoin(birthYear, now)) next.delete('age');
  else next.add('age');
  return next;
}

/** 약관 문서 버전. 약관 내용이 바뀌면 올린다 (지금은 기록용) */
export const termsVersion = '2026-12';

/** DB consents.consent_type 값 */
export const consentType: Record<TermsItem, string> = {
  age: 'age_14',
  service: 'terms',
  privacy: 'privacy',
  adPersonalization: 'ad_personalization',
  benefitPush: 'marketing_push',
};

/** 동의한 consent_type 목록에 필수 항목이 모두 있는지 (있으면 온보딩을 마친 회원) */
export function hasAllRequiredConsents(agreedTypes: Iterable<string>): boolean {
  const types = new Set(agreedTypes);
  return requiredTerms.every((t) => types.has(consentType[t]));
}
