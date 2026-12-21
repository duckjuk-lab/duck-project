import { useQuery } from '@tanstack/react-query';
import { queryKeys, type RedemptionRecord } from '@dukbune/api';
import { addBusinessDays, deliveryBusinessDays } from '@dukbune/core';
import { useApi } from '../app/api';
import { loadOf, type Load } from '../app/load';
import { sampleProducts, type Coupon, type Delivery } from '../sample/catalog';
import { useSample } from '../sample/store';

/** 서버의 교환 기록 → 기프티콘함 카드. 앱에 없는 상품(운영 테스트 상품)은 뺀다 */
export function deliveriesFromHistory(rows: readonly RedemptionRecord[]): Delivery[] {
  return rows.flatMap((r) => {
    const product = sampleProducts.find((p) => p.id === r.appId);
    if (!product) return [];
    return [
      {
        id: r.id,
        product,
        requestedAt: r.createdAt,
        deliverBy: addBusinessDays(r.createdAt, deliveryBusinessDays),
        status: r.status === 'failed' ? ('needsReview' as const) : r.status === 'succeeded' ? ('sent' as const) : ('preparing' as const),
      },
    ];
  });
}

/**
 * 내 기프티콘과 교환 신청. 예시(가짜 API)는 예시 상태를, 진짜 서버는 교환 기록(redemptions)을 보여 준다.
 * 바코드는 발급 공급사가 붙어야 생기므로 진짜 서버의 coupons 는 아직 비어 있다.
 */
export function useMyGifts(): { coupons: readonly Coupon[]; deliveries: readonly Delivery[]; received: number | null; load: Load } {
  const api = useApi();
  const coupons = useSample((s) => s.coupons);
  const local = useSample((s) => s.deliveries);
  const history = useQuery({ queryKey: queryKeys.redemptions, queryFn: () => api.redemption.history(), enabled: !api.samples });
  if (api.samples) return { coupons, deliveries: local, received: coupons.length, load: loadOf() };
  const deliveries = deliveriesFromHistory(history.data ?? []);
  return { coupons, deliveries, received: history.data ? deliveries.filter((d) => d.status === 'sent').length : null, load: loadOf(history) };
}
