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

/** 알림 시각: 방금 / N분 전 / N시간 전 / N일 전 */
export function timeAgo(at: Date, now: Date): string {
  const min = Math.floor((now.getTime() - at.getTime()) / 60_000);
  if (min < 1) return '방금';
  if (min < 60) return `${min}분 전`;
  if (min < 24 * 60) return `${Math.floor(min / 60)}시간 전`;
  return `${Math.floor(min / (24 * 60))}일 전`;
}

/** 내역 날짜 머리: `12월 18일 오늘` / `12월 17일 어제` / `12월 3일` */
export function dayHeading(at: Date, now: Date): string {
  const base = `${at.getMonth() + 1}월 ${at.getDate()}일`;
  const diff = calendarDaysBetween(at, now);
  return diff === 0 ? `${base} 오늘` : diff === 1 ? `${base} 어제` : base;
}

/** 시각: `오후 3:05` */
export function clockLabel(at: Date): string {
  const h = at.getHours();
  return `${h < 12 ? '오전' : '오후'} ${h % 12 === 0 ? 12 : h % 12}:${String(at.getMinutes()).padStart(2, '0')}`;
}

/** 함께한 날: 시작한 날을 1일째로 */
export function daysTogether(since: Date, now: Date): number {
  return calendarDaysBetween(since, now) + 1;
}
