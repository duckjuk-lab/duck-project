import type { MockApiOptions, MockLedgerRow } from '@dukbune/api';
import { productById, routes, type AppRoute, type SampleState, type TabId } from '@dukbune/features';
import { addBusinessDays, deliveryBusinessDays } from '@dukbune/core';
import type { Channel } from '@dukbune/platform';

/** 칸의 처음 상태. 칸을 열 때마다 지금 시간으로 새로 만든다 */
export interface Seed {
  api: Omit<MockApiOptions, 'clock' | 'latency' | 'onboarded'>;
  sample: Partial<SampleState>;
}

/** 화면 모음의 칸 하나: 어떤 상태로 어느 화면을 여는지 */
export interface Scenario {
  id: string;
  title: string;
  /** 이 칸에서 볼 것. 없으면 주소를 보여 준다 */
  note?: string;
  route: AppRoute;
  tab?: TabId;
  onboarded: boolean;
  channel: Channel;
  /** 광고를 낼 수 없는 상태 (토스 자연 유입 500명 전, 에러 1005) */
  adsBlocked?: boolean;
  /** 오늘 이 시각으로 고정한다 (밥 시간) */
  at?: { hour: number; minute: number };
  seed?: (base: Seed, now: Date) => Seed;
}

export interface Section {
  title: string;
  description?: string;
  items: readonly Scenario[];
}

const day = 86_400_000;
const hour = 3_600_000;

/** Flutter 화면 모음과 같은 예시 회원: 12,480P, 먹이 12개, 강아지 3단계, 어제까지 3일 연속 출석 */
export function baseSeed(now: Date): Seed {
  const at = (daysAgo: number, h: number, m: number) => new Date(now.getFullYear(), now.getMonth(), now.getDate() - daysAgo, h, m).toISOString();
  const point = (created_at: string, delta: number, source: string, detail?: string): MockLedgerRow => ({ currency: 'point', delta, source, created_at, detail });
  const care = (created_at: string, delta: number, source: string): MockLedgerRow => ({ currency: 'care', delta, source, created_at });
  const seedLedger = [
    point(new Date(2026, 0, 31, 9).toISOString(), 320, 'attendance'),
    point(at(2, 8, 2), 1, 'attendance'),
    point(at(2, 12, 10), 3000, 'offerwall', '펫보험 무료 견적 받기'),
    point(at(2, 19, 45), -5200, 'redemption', '카페 라떼 T'),
    point(at(1, 8, 30), 1, 'attendance'),
    point(at(1, 21, 4), 2, 'ad_bonus'),
    // 오늘 먹이 3개를 밥 시간이 아닐 때 줬다
    ...[1, 2, 3].map((m) => care(at(0, 0, m), -1, 'feed')),
    care(at(0, 0, 5), 6, 'ad:home_mission'),
    point(at(0, 9, 12), 1, 'attendance'),
    point(at(0, 9, 34), 1, 'quiz', '오늘의 퀴즈'),
    point(at(0, 9, 52), 3, 'ad_bonus'),
  ];
  const sum = (currency: string) => seedLedger.filter((r) => r.currency === currency).reduce((s, r) => s + r.delta, 0);
  return {
    api: {
      seedLedger,
      opening: { point: 12_480 - sum('point'), care: 12 - sum('care') },
      pet: { species: 'dog', totalFed: 1008, adoptedAt: new Date(now.getTime() - 23 * day), lastFedAt: new Date(now.getTime() - 9 * hour) },
      attendance: { streak: 3, lastDay: new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1), lastProtectedOn: null, monthDays: 3 },
      adUsed: { home_mission: 3 },
    },
    sample: { account: { name: '김덕분', provider: 'kakao' }, adNextAt: new Date(now.getTime() + 4 * 60_000 + 12_000) },
  };
}

const withPoints = (seed: Seed, points: number): Seed => ({ ...seed, api: { ...seed.api, opening: { ...seed.api.opening, point: (seed.api.opening?.point ?? 0) - 12_480 + points } } });
const withSample = (sample: Partial<SampleState>) => (seed: Seed): Seed => ({ ...seed, sample: { ...seed.sample, ...sample } });
const attended = (seed: Seed, now: Date, streak: number): Seed => ({ ...seed, api: { ...seed.api, attendance: { streak, lastDay: new Date(now.getFullYear(), now.getMonth(), now.getDate()), lastProtectedOn: null, monthDays: streak } } });

const nextOdds = [
  { points: 1, percent: 60 },
  { points: 2, percent: 27 },
  { points: 3, percent: 9 },
  { points: 5, percent: 3 },
  { points: 50, percent: 1 },
];
/** 오늘 출석하고 점심밥을 준 상태: 안 연 상자 2개 */
const withBoxes = (s: Seed, now: Date): Seed => {
  const base = attended(s, now, 4);
  const lunchFeed: MockLedgerRow = { currency: 'care', delta: -1, source: 'feed', created_at: new Date(now.getFullYear(), now.getMonth(), now.getDate(), 11, 30).toISOString() };
  return { ...base, api: { ...base.api, seedLedger: [...(base.api.seedLedger ?? []), lunchFeed] } };
};

const app = { onboarded: true, channel: 'app' as const };
const onboarding = { onboarded: false, channel: 'app' as const };
const toss = { onboarded: true, channel: 'toss' as const };
const lunch = { hour: 12, minute: 10 };
const americano = 'iced-americano';
const exchange = withSample({ productId: americano });

/** Flutter 화면 모음(app/gallery.dart)과 같은 순서. 주소의 번호도 같다 (#/gallery/2-3) */
const flutterSections: readonly { title: string; description?: string; items: readonly Omit<Scenario, 'id'>[] }[] = [
  {
    title: '온보딩',
    items: [
      { ...onboarding, title: '로그인', route: routes.login },
      { ...onboarding, title: '약관 동의', route: routes.agree },
      { ...onboarding, title: '반려동물 여부 1/3', route: routes.guardian },
      { ...onboarding, title: '펫 고르기 2/3', route: routes.petPick },
      { ...onboarding, title: '첫 먹이 따라 하기 3/3', route: routes.firstFeed },
      { ...onboarding, title: '첫 출석', route: routes.firstPoint },
      { ...onboarding, title: '알림 허용 안내', route: routes.notifyAsk },
    ],
  },
  {
    title: '하단 탭',
    items: [
      { ...app, title: '홈', route: routes.root, tab: 'home' },
      { ...app, title: '혜택', route: routes.root, tab: 'benefit' },
      { ...app, title: '펫', route: routes.root, tab: 'pet' },
      { ...app, title: 'MY', route: routes.root, tab: 'my' },
    ],
  },
  {
    title: '보상',
    items: [
      { ...app, title: '출석 보상', route: routes.attendance },
      { ...app, title: '광고 보너스', route: routes.adBonus, seed: withSample({ lastAdBonus: 3 }) },
      { ...app, title: '룰렛', route: routes.roulette },
      { ...app, title: '확률표', route: routes.odds },
      { ...app, title: '전면 광고 자리', route: routes.interstitial },
      { ...app, title: '포인트 충전소', route: routes.pointStation },
      { ...app, title: '오늘의 퀴즈', route: routes.quiz },
      { ...app, title: '브랜드 퀴즈', route: routes.brandQuiz },
    ],
  },
  {
    title: '펫',
    items: [
      { ...app, title: '단계 업', route: routes.petStageUp },
      { ...app, title: '다 자람', route: routes.petGrown },
    ],
  },
  {
    title: '교환 · 기프티콘 · 포인트',
    items: [
      { ...app, title: '제휴 상품 목록', route: routes.products },
      { ...app, title: '교환하기', route: routes.exchange, seed: exchange },
      { ...app, title: '기프티콘', route: routes.coupon, seed: withSample({ couponId: 'sample-1' }) },
      { ...app, title: '기프티콘함', route: routes.coupons },
      { ...app, title: '포인트 내역', route: routes.points },
    ],
  },
  {
    title: 'MY · 설정 · 고객센터',
    items: [
      { ...app, title: '알림함', route: routes.inbox },
      { ...app, title: '설정', route: routes.settings },
      { ...app, title: '알림 설정', route: routes.notificationSettings },
      { ...app, title: '공지사항', route: routes.notices },
      { ...app, title: '고객센터', route: routes.support },
      { ...app, title: '1:1 문의', route: routes.inquiry },
      { ...app, title: '약관 목록', route: routes.terms },
      { ...app, title: '약관 전문', route: routes.termsDetail, seed: withSample({ termsId: 'privacy' }) },
    ],
  },
  {
    title: '상태별로 보기',
    description: '평소엔 잘 안 보이는 상태를 미리 맞춰 둔 칸이에요',
    items: [
      { ...app, title: '밥 시간 (점심 12시)', note: '펫 카드 밥 시간 배지', route: routes.root, tab: 'home', at: lunch },
      { ...app, title: '밥 시간 3칸 (점심 12시)', note: '먹이 주기를 누르면 점심이 채워져요', route: routes.root, tab: 'pet', at: lunch },
      { ...app, title: '오래 쉬다 온 펫', note: '기다렸어요 상태', route: routes.root, tab: 'pet', seed: (s, now) => ({ ...s, api: { ...s.api, pet: { ...s.api.pet!, lastFedAt: new Date(now.getTime() - 3 * day) } } }) },
      {
        ...app,
        title: '어제 쉬어서 연속이 끊김',
        note: '출석하기를 누르면 "연속을 지킬까요?"',
        route: routes.root,
        tab: 'home',
        seed: (s, now) => ({ ...s, api: { ...s.api, attendance: { streak: 12, lastDay: new Date(now.getFullYear(), now.getMonth(), now.getDate() - 2), lastProtectedOn: null, monthDays: 12 } } }),
      },
      {
        ...app,
        title: '목표 상품 모으는 중',
        note: '목표 진행 + 더기가 충전소 미션 하나 추천',
        route: routes.root,
        tab: 'home',
        seed: (s, now) => withSample({ goalProductId: 'gift-card-10000' })(withPoints(attended(s, now, 5), 6000)),
      },
      { ...app, title: '목표 상품을 교환한 뒤', note: '포인트 카드에 다음 목표 고르기', route: routes.root, tab: 'home', seed: withSample({ goalReachedId: americano }) },
      { ...app, title: '미션 상자가 도착함', note: '출석·점심 상자를 광고 보고 열기', route: routes.root, tab: 'home', at: lunch, seed: withBoxes },
      { ...app, title: '확률표 (바뀌기 3일 전)', note: '언제부터 어떻게 바뀌는지', route: routes.odds, seed: (s, now) => ({ ...s, api: { ...s.api, rouletteUpcoming: { from: new Date(now.getTime() + 3 * day), odds: nextOdds } } }) },
      { ...app, title: '리뷰 요청 (단계 업)', note: '계속하기를 누르면 스토어 리뷰 창 자리', route: routes.petStageUp },
      { ...app, title: '리뷰 요청 (14일 연속 출석)', note: '닫기(X)를 누르면 스토어 리뷰 창 자리', route: routes.attendance, seed: (s, now) => attended(s, now, 14) },
      { ...app, title: '포인트가 모자란 교환', route: routes.exchange, seed: (s) => exchange(withPoints(s, 1000)) },
      { ...app, title: '광고가 모자란 교환', note: '서버가 판단하면 켜져요', route: routes.exchange, seed: withSample({ productId: americano, gate: { gate: 'needAds', adsNeeded: 2 } }) },
      { ...app, title: '오늘 교환 마감', note: '서버가 판단하면 켜져요', route: routes.exchange, seed: withSample({ productId: americano, gate: { gate: 'closedToday' } }) },
      {
        ...app,
        title: '발송 준비 중',
        note: '교환한 뒤 기프티콘함 맨 위',
        route: routes.coupons,
        seed: (s, now) =>
          withSample({
            deliveries: [
              { id: 'gallery-preparing', product: productById(americano), requestedAt: now, deliverBy: addBusinessDays(now, deliveryBusinessDays), status: 'preparing' },
              { id: 'sample-review', product: productById('store-voucher'), requestedAt: new Date(now.getTime() - 2 * day), deliverBy: new Date(now.getTime() + day), status: 'needsReview' },
            ],
          })(s),
      },
    ],
  },
];

/** Flutter 화면 모음에 없던 칸: 새로 만든 화면과 토스 미니앱에서 다르게 보이는 화면 */
const extraSection: Section = {
  title: '토스 미니앱 · 그 밖의 화면',
  description: '토스 안에서 열면 위 막대는 토스가 그리고, 하단 탭은 떠 있는 모양이에요',
  items: [
    { ...toss, id: 'toss-terms', title: '토스 · 약관 동의', route: routes.root, onboarded: false },
    { ...toss, id: 'toss-home', title: '토스 · 홈', route: routes.root, tab: 'home' },
    { ...toss, id: 'toss-benefit', title: '토스 · 혜택', route: routes.root, tab: 'benefit' },
    { ...toss, id: 'toss-pet', title: '토스 · 펫', route: routes.root, tab: 'pet' },
    { ...toss, id: 'toss-my', title: '토스 · MY', route: routes.root, tab: 'my' },
    { ...toss, id: 'ads-blocked', title: '토스 · 광고 없음', note: '자연 유입 500명 전 (에러 1005)', route: routes.root, tab: 'home', adsBlocked: true },
    { ...toss, id: 'toss-settings', title: '토스 · 설정', route: routes.settings },
    { ...app, id: 'licenses', title: '오픈소스 라이선스', route: routes.licenses },
    { ...app, id: 'withdraw', title: '탈퇴하기', route: routes.withdraw },
  ],
};

const mainSections: readonly Section[] = flutterSections.map((s, si) => ({ ...s, items: s.items.map((item, i) => ({ ...item, id: `${si}-${i}` })) }));
/** Flutter 와 같은 화면 수 */
export const mainCount = mainSections.reduce((n, s) => n + s.items.length, 0);
export const sections: readonly Section[] = [...mainSections, extraSection];

export const allScenarios = sections.flatMap((s) => s.items);
export const defaultScenario: Scenario = { ...app, id: 'app', title: '덕분에', route: routes.root };
