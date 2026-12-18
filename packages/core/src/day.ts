/**
 * 날짜 계산. 기기 현지 시각(한국) 기준 달력 날짜로 센다. Dart DateTime(로컬) 과 같은 결과를 낸다.
 */

/** 그날 0시 */
export function startOfDay(t: Date): Date {
  return new Date(t.getFullYear(), t.getMonth(), t.getDate());
}

export function addDays(t: Date, days: number): Date {
  return new Date(t.getFullYear(), t.getMonth(), t.getDate() + days, t.getHours(), t.getMinutes(), t.getSeconds(), t.getMilliseconds());
}

export function isSameDay(a: Date, b: Date): boolean {
  return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
}

/** a 가 b 의 전날인지 */
export function isDayBefore(a: Date, b: Date): boolean {
  return isSameDay(a, addDays(startOfDay(b), -1));
}

/** from 에서 to 까지 달력 날짜 차이 (시각은 무시) */
export function calendarDaysBetween(from: Date, to: Date): number {
  const a = Date.UTC(from.getFullYear(), from.getMonth(), from.getDate());
  const b = Date.UTC(to.getFullYear(), to.getMonth(), to.getDate());
  return Math.round((b - a) / 86_400_000);
}

/** 'YYYY-MM-DD' (서버 date 열) → 그날 0시 (현지) */
export function parseDay(value: string): Date {
  const [y, m, d] = value.split('-').map(Number);
  return new Date(y ?? 0, (m ?? 1) - 1, d ?? 1);
}
