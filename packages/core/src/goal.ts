/**
 * 목표 상품·교환 조건. Flutter: features/redemption/application/goal.dart
 */

/** 교환 조건 (기획서 3-8). needAds: 받은 보상만큼 광고를 봐 준 분께 먼저, closedToday: 오늘 처리량이 다 참 */
export type ExchangeGate = { gate: 'open' } | { gate: 'needAds'; adsNeeded: number } | { gate: 'closedToday' };

/** 지금 포인트에 earn 을 더하면 목표 상품 값의 몇 %인지 (내림, 100 미만) */
export function goalPercentAfter({ points, earn, price }: { points: number; earn: number; price: number }): number {
  const p = Math.floor(((points + earn) * 100) / price);
  return Math.min(99, Math.max(0, p));
}
