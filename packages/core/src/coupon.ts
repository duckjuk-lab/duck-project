/**
 * 기프티콘 만료·발송 규칙. Flutter: features/redemption/application/catalog.dart
 */
import { calendarDaysBetween, startOfDay } from './day';

/** 이 날 수 안에 만료되면 "곧 만료" */
export const couponExpiringDays = 7;
/** 교환하고 기프티콘이 올 때까지 걸리는 영업일 */
export const deliveryBusinessDays = 3;

export interface CouponExpiry {
  validUntil: Date;
  used: boolean;
}

/** 만료까지 남은 날 (오늘 만료면 0, 지났으면 음수) */
export function couponDaysLeft(c: CouponExpiry, now: Date): number {
  return calendarDaysBetween(now, c.validUntil);
}

/** 7일 안에 만료되는 안 쓴 기프티콘 (D-n 배지, 맨 위) */
export function isExpiringSoon(c: CouponExpiry, now: Date): boolean {
  const left = couponDaysLeft(c, now);
  return !c.used && left >= 0 && left <= couponExpiringDays;
}

/** 사용 표시 없이 유효기간이 지난 기프티콘 */
export function isExpired(c: CouponExpiry, now: Date): boolean {
  return !c.used && couponDaysLeft(c, now) < 0;
}

/** 만료가 가까운 것부터 */
export function sortByExpiry<T extends CouponExpiry>(coupons: Iterable<T>): T[] {
  return [...coupons].sort((a, b) => a.validUntil.getTime() - b.validUntil.getTime());
}

/** from 에서 주말을 빼고 days 영업일 뒤 (공휴일은 서버가 판단) */
export function addBusinessDays(from: Date, days: number): Date {
  const d = startOfDay(from);
  let left = days;
  while (left > 0) {
    d.setDate(d.getDate() + 1);
    const weekday = d.getDay();
    if (weekday !== 0 && weekday !== 6) left -= 1;
  }
  return d;
}

/** 교환 신청 뒤 상태: 발급 요청함 / 검토에서 막힘(포인트 돌려줌) */
export type DeliveryStatus = 'preparing' | 'needsReview';
