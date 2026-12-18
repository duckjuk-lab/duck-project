/**
 * 서버 없이 화면을 띄우는 가짜 API. 토스 로그인(개발자 계정 필요)이 붙기 전까지 개발·테스트에 쓴다.
 * createApi 와 같은 모양이고, 값은 메모리에만 둔다 (앱을 다시 켜면 처음부터).
 * 지급 규칙은 서버 RPC 와 같게 흉내만 낸다: 실제 규칙은 언제나 서버가 정한다.
 */
import {
  attendanceFood,
  attendancePoints,
  defaultRouletteOdds,
  emptyAttendanceRecord,
  hasAllRequiredConsents,
  consentType,
  isDayBefore,
  isSameDay,
  startOfDay,
  type AttendanceRecord,
  type TermsItem,
} from '@dukbune/core';
import { ApiError } from './errors';
import { walletFromRows, type AdClaimResult, type AdPlacement, type Api, type Channel, type GamePet } from './api';

interface LedgerRow {
  currency: 'point' | 'care';
  delta: number;
  source: string;
  created_at: string;
}

export interface MockApiOptions {
  clock?: () => Date;
  /** 처음 상태: 온보딩을 마친 회원으로 시작 */
  onboarded?: boolean;
  /** 응답을 늦춰 로딩 화면을 본다 (ms) */
  latency?: number;
}

const mockPlacements: AdPlacement[] = [
  { placement: 'home_mission', providers: ['toss'], adUnitIds: {}, dailyCap: 10, rewardFood: 10, rewardPoints: 0 },
  { placement: 'roulette_extra', providers: ['toss'], adUnitIds: {}, dailyCap: 1, rewardFood: 0, rewardPoints: 0 },
];

export function createMockApi({ clock = () => new Date(), onboarded = false, latency = 0 }: MockApiOptions = {}): Api {
  const ledger: LedgerRow[] = [];
  let attendance: AttendanceRecord = emptyAttendanceRecord;
  let pet: GamePet | null = null;
  let agreedTypes: string[] = [];
  const adClaims = new Map<string, AdClaimResult>();
  const adUsed = new Map<string, { day: Date; used: number }>();

  const wait = <T>(value: T): Promise<T> => (latency > 0 ? new Promise((r) => setTimeout(() => r(value), latency)) : Promise.resolve(value));
  const post = (currency: LedgerRow['currency'], delta: number, source: string) => {
    ledger.push({ currency, delta, source, created_at: clock().toISOString() });
  };
  const balance = (currency: LedgerRow['currency']) => ledger.filter((r) => r.currency === currency).reduce((s, r) => s + r.delta, 0);

  if (onboarded) {
    const now = clock();
    agreedTypes = Object.values(consentType);
    pet = { species: 'dog', totalFed: 1, adoptedAt: now, lastFedAt: now };
  }

  const notInMock = (name: string) => () => Promise.reject(new ApiError(`mock: ${name} 는 아직 없어요`, 'mock'));

  return {
    attendance: {
      status: () => wait(attendance),
      checkIn(protect = false) {
        const today = startOfDay(clock());
        const last = attendance.lastDay;
        if (last && isSameDay(last, today)) return wait(attendance);
        const continued = last !== null && (isDayBefore(last, today) || protect);
        attendance = {
          streak: continued ? attendance.streak + 1 : 1,
          lastDay: today,
          lastProtectedOn: protect ? today : attendance.lastProtectedOn,
          monthDays: last && last.getMonth() === today.getMonth() ? attendance.monthDays + 1 : 1,
        };
        post('point', attendancePoints, 'attendance');
        post('care', attendanceFood, 'attendance');
        return wait(attendance);
      },
    },

    wallet: {
      snapshot: () =>
        wait(
          walletFromRows({
            wallets: [
              { currency: 'point', balance: balance('point') },
              { currency: 'care', balance: balance('care') },
            ],
            ledger: [...ledger].reverse(),
            month: ledger.filter((r) => r.currency === 'point'),
            now: clock(),
          }),
        ),
      myEarnedPoints: () => wait(ledger.filter((r) => r.currency === 'point' && r.delta > 0).reduce((s, r) => s + r.delta, 0)),
    },

    pet: {
      current: () => wait(pet),
      async choose(species: string) {
        pet = { species, totalFed: 0, adoptedAt: clock(), lastFedAt: null };
        return wait(null);
      },
      async welcomeFeed() {
        if (pet && pet.totalFed === 0) pet = { ...pet, totalFed: 1, lastFedAt: clock() };
        return wait(null);
      },
      async feed(count: number) {
        if (count < 1 || count > balance('care')) throw new ApiError('먹이가 모자라요', 'insufficient_balance');
        post('care', -count, 'feed');
        if (pet) pet = { ...pet, totalFed: pet.totalFed + count, lastFedAt: clock() };
        return wait(balance('care'));
      },
      play: notInMock('pet.play'),
      startNext: notInMock('pet.startNext'),
    },

    quiz: {
      today: notInMock('quiz.today'),
      submit: notInMock('quiz.submit'),
      reveal: notInMock('quiz.reveal'),
    },

    rewards: {
      claimFood: notInMock('rewards.claimFood'),
      claimMission: notInMock('rewards.claimMission'),
      openTodayBox: notInMock('rewards.openTodayBox'),
      rouletteOdds: () => wait({ odds: defaultRouletteOdds, upcoming: null }),
      recentRouletteWins: () => wait([]),
    },

    ads: {
      placements: (channel: Channel) => wait(channel === 'toss' || channel === 'app' ? mockPlacements : []),
      async claim({ placement, requestId }) {
        const done = adClaims.get(requestId);
        if (done) return wait(done);
        const config = mockPlacements.find((p) => p.placement === placement);
        if (!config) throw new ApiError('없는 광고 자리예요', 'unknown_placement');
        const today = startOfDay(clock());
        const prev = adUsed.get(placement);
        const used = prev && isSameDay(prev.day, today) ? prev.used : 0;
        if (used >= config.dailyCap) throw new ApiError('오늘 광고를 다 봤어요', 'limit_reached');
        adUsed.set(placement, { day: today, used: used + 1 });
        if (config.rewardFood > 0) post('care', config.rewardFood, 'ad');
        const result: AdClaimResult = { food: config.rewardFood, pointsPending: config.rewardPoints, used: used + 1, cap: config.dailyCap };
        adClaims.set(requestId, result);
        return wait(result);
      },
      usedToday() {
        const today = startOfDay(clock());
        const out: Record<string, number> = {};
        for (const [placement, u] of adUsed) if (isSameDay(u.day, today)) out[placement] = u.used;
        return wait(out);
      },
    },

    flags: {
      forChannel: (channel: Channel) => wait({ rewards: true, redemption: false, roulette: true, offerwall: channel === 'app', steps: channel === 'app' }),
    },

    redemption: {
      request: notInMock('redemption.request'),
      productIdByAppId: () => wait(null),
      history: () => wait([]),
    },

    inbox: { list: () => wait([]) },
    notices: { list: () => wait([]) },

    consents: {
      async save(agreed: ReadonlySet<TermsItem>) {
        agreedTypes = [...agreed].map((t) => consentType[t]);
        return wait(undefined);
      },
      hasRequired: () => wait(hasAllRequiredConsents(agreedTypes)),
    },

    profile: {
      setBirthYear: () => wait(null),
      setRealPet: () => wait(null),
      withdraw: notInMock('profile.withdraw'),
    },
  };
}
