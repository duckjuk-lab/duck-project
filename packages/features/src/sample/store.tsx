import { createContext, useContext, useEffect, useState, type ReactNode } from 'react';
import type { StorageService } from '@dukbune/platform';
import { createStore, useStore, type StoreApi } from 'zustand';
import { addBusinessDays, deliveryBusinessDays, pickByOdds, defaultRouletteOdds, rouletteAdSpinLimit, type ExchangeGate } from '@dukbune/core';
import { sampleCoupons, sampleDeliveries, sampleProducts, type Coupon, type Delivery, type Product } from './catalog';
import { participationOf, sampleOffers, sampleParticipations, type Offer, type Participation } from './offers';

/**
 * 서버가 아직 없는 화면(충전소·룰렛·교환·기프티콘·목표 상품)의 예시 상태. Flutter 의 Riverpod 컨트롤러를 옮긴 것.
 * 앱을 다시 켜면 처음으로 돌아간다. 포인트가 오가는 일은 가짜 API(api.samples)가 있을 때만 한다:
 * 진짜 서버에 붙은 앱에서는 '준비 중이에요'만 보여 주고 포인트를 만들지 않는다.
 */
export interface SampleState {
  /** 소셜 로그인 계정 (단독 앱). 로그인 연동 전 예시 */
  account: { name: string; provider: 'kakao' | 'google' } | null;
  goalProductId: string | null;
  /** 방금 교환한 목표 상품 (홈 카드가 다음 목표를 권한다) */
  goalReachedId: string | null;
  coupons: readonly Coupon[];
  deliveries: readonly Delivery[];
  /** 본인인증 여부 (첫 교환 때 한 번) */
  verified: boolean;
  gate: ExchangeGate;
  offerConsented: boolean;
  /** 충전소 미션. 광고사가 붙기 전 진짜 서버에서는 비어 있다 */
  offers: readonly Offer[];
  participations: readonly Participation[];
  rouletteFreeUsed: boolean;
  rouletteAdSpins: number;
  interstitialShown: boolean;
  /** 다음 광고를 볼 수 있는 시각 */
  adNextAt: Date | null;
  /** 마지막 광고 보너스 포인트 */
  lastAdBonus: number;
  /** 오늘 선물 상자를 광고 보고 2배로 받았는지 */
  giftDoubled: boolean;
  /** 스토어 리뷰를 이미 물었는지 */
  reviewAsked: boolean;
  ownedDecor: readonly string[];
  /** 교환·기프티콘·약관 전문 화면이 볼 항목 */
  productId: string | null;
  /** 상품 목록을 '바꿀 수 있어요'만 켠 채로 연다 (소멸 전에 바꾸기) */
  affordableOnly: boolean;
  couponId: string | null;
  termsId: string | null;
  /** 위에 쌓인 화면에서 옮겨 갈 탭 (useGoTab) */
  pendingTab: 'home' | 'benefit' | 'pet' | 'my' | null;
  /** 펫 탭을 열 때 내려가 보여 줄 자리 (useGoPetSection) */
  petSection: PetSection | null;
}

/** 펫 탭 안에서 바로 갈 수 있는 자리 */
export type PetSection = 'top' | 'tasks' | 'steps' | 'decor';

export const initialSampleState = (now: Date): SampleState => ({
  account: null,
  goalProductId: null,
  goalReachedId: null,
  coupons: sampleCoupons(now),
  deliveries: sampleDeliveries(now),
  verified: false,
  gate: { gate: 'open' },
  offerConsented: false,
  offers: sampleOffers,
  participations: sampleParticipations(now),
  rouletteFreeUsed: false,
  rouletteAdSpins: 0,
  interstitialShown: false,
  adNextAt: null,
  lastAdBonus: 0,
  giftDoubled: false,
  reviewAsked: false,
  ownedDecor: ['check-scarf'],
  productId: null,
  affordableOnly: false,
  couponId: null,
  termsId: null,
  pendingTab: null,
  petSection: null,
});

/** 진짜 서버에 붙었을 때: 받은 적 없는 기프티콘이나 참여하지 않은 미션을 보여 주지 않는다 */
const serverState = { coupons: [], deliveries: [], offers: [], participations: [], ownedDecor: [] } satisfies Partial<SampleState>;

/** 목표 상품은 서버에 자리가 없어 기기에 적어 둔다 */
const goalStorageKey = 'goal-product';

const SampleContext = createContext<StoreApi<SampleState> | null>(null);

/** server: 진짜 서버에 붙었을 때 주는 기기 저장소. 없으면 예시(가짜 API) */
export function SampleProvider({ now, initial, server, children }: { now: Date; initial?: Partial<SampleState>; server?: StorageService; children: ReactNode }) {
  const [store] = useState(() => createStore<SampleState>(() => ({ ...initialSampleState(now), ...(server ? serverState : null), ...initial })));
  useEffect(() => {
    if (!server) return;
    let chosen = false;
    const stop = store.subscribe((s, prev) => {
      if (s.goalProductId === prev.goalProductId) return;
      chosen = true;
      void (s.goalProductId ? server.setItem(goalStorageKey, s.goalProductId) : server.removeItem(goalStorageKey)).catch(() => undefined);
    });
    server
      .getItem(goalStorageKey)
      .then((id) => {
        // 읽는 사이에 새로 고른 목표를 덮어쓰지 않는다. 없어진 상품이면 잊는다
        if (!chosen && id && sampleProducts.some((p) => p.id === id)) store.setState({ goalProductId: id });
      })
      .catch(() => undefined);
    return stop;
  }, [server, store]);
  return <SampleContext.Provider value={store}>{children}</SampleContext.Provider>;
}

export function useSampleStore(): StoreApi<SampleState> {
  const store = useContext(SampleContext);
  if (!store) throw new Error('useSample: SampleProvider 안에서 써야 해요');
  return store;
}

export const useSample = <T,>(select: (s: SampleState) => T): T => useStore(useSampleStore(), select);

/** 예시 상태를 바꾸는 일들. 포인트는 부르는 쪽이 api.samples 로 넣고 뺀다 */
export function sampleActions(store: StoreApi<SampleState>) {
  const { getState: get, setState: set } = store;
  return {
    setGoal: (goalProductId: string | null) => set({ goalProductId, goalReachedId: goalProductId ? null : get().goalReachedId }),
    /** 교환 신청. 기프티콘은 3영업일 안에 온다 (오늘 마감이면 하루 더) */
    exchange(product: Product, now: Date): Delivery {
      const s = get();
      const delivery: Delivery = {
        id: `local-${s.coupons.length + s.deliveries.length + 1}`,
        product,
        requestedAt: now,
        deliverBy: addBusinessDays(now, deliveryBusinessDays + (s.gate.gate === 'closedToday' ? 1 : 0)),
        status: 'preparing',
      };
      const reached = s.goalProductId === product.id;
      set({ deliveries: [delivery, ...s.deliveries], verified: true, ...(reached ? { goalProductId: null, goalReachedId: product.id } : null) });
      return delivery;
    },
    /** 광고를 한 번 봤다: 교환에 모자란 광고 수를 줄인다 (진짜 서버는 서버가 센다) */
    adWatched() {
      const { gate } = get();
      if (gate.gate !== 'needAds') return;
      set({ gate: gate.adsNeeded > 1 ? { gate: 'needAds', adsNeeded: gate.adsNeeded - 1 } : { gate: 'open' } });
    },
    markUsed: (id: string) => set({ coupons: get().coupons.map((c) => (c.id === id ? { ...c, used: true } : c)) }),
    joinOffer(offer: Offer, at: Date) {
      const { participations } = get();
      if (participationOf(participations, offer.id)) return;
      set({ offerConsented: true, participations: [{ offer, status: 'pending', at, inquired: false }, ...participations] });
    },
    inquireOffer: (id: string) => set({ participations: get().participations.map((p) => (p.offer.id === id ? { ...p, inquired: true } : p)) }),
    /** 한 번 돌린다. 무료 1회부터 쓰고, 없으면 광고 보고 돌리기. 못 돌리면 null */
    spin(hasFree: boolean): number | null {
      const s = get();
      const free = hasFree && !s.rouletteFreeUsed;
      if (!free && s.rouletteAdSpins >= rouletteAdSpinLimit) return null;
      set(free ? { rouletteFreeUsed: true } : { rouletteAdSpins: s.rouletteAdSpins + 1 });
      return pickByOdds(defaultRouletteOdds, Math.floor(Math.random() * 100));
    },
  };
}

export function useSampleActions() {
  const store = useSampleStore();
  const [actions] = useState(() => sampleActions(store));
  return actions;
}
