/**
 * 서버 없이 화면을 띄우는 가짜 API. 토스 로그인(개발자 계정 필요)이 붙기 전까지 개발·테스트에 쓴다.
 * createApi 와 같은 모양이고, 값은 메모리에만 둔다 (앱을 다시 켜면 처음부터).
 * 지급 규칙은 서버 RPC 와 같게 흉내만 낸다: 실제 규칙은 언제나 서버가 정한다.
 */
import {
  affectionDailyPlays,
  attendanceCycle,
  attendanceFood,
  attendanceGiftPoints,
  attendancePoints,
  quizFood,
  quizPoints,
  defaultRouletteOdds,
  emptyAttendanceRecord,
  hasAllRequiredConsents,
  consentType,
  isDayBefore,
  isSameDay,
  josa,
  speciesInfo,
  startOfDay,
  type PetSpecies,
  type AffectionRecord,
  type AttendanceRecord,
  type InboxItem,
  type InquiryKind,
  inquiryDailyLimit,
  inquiryReady,
  type QuizKind,
  type RouletteOddsState,
  type QuizQuestion,
  type TermsItem,
} from '@dukbune/core';
import { ApiError } from './errors';
import { walletFromRows, type AdClaimResult, type AdPlacement, type Api, type Channel, type GamePet } from './api';

export interface MockLedgerRow {
  currency: 'point' | 'care';
  delta: number;
  source: string;
  created_at: string;
  detail?: string;
}

export interface MockApiOptions {
  clock?: () => Date;
  /** 처음 상태: 온보딩을 마친 회원으로 시작 */
  onboarded?: boolean;
  /** 응답을 늦춰 로딩 화면을 본다 (ms) */
  latency?: number;
  /** 처음부터 있는 원장 기록 (오래전 적립 같은 상태를 보려고) */
  seedLedger?: readonly MockLedgerRow[];
  /** 내역에는 없는 처음 잔액 (예시 화면의 12,480P 처럼) */
  opening?: { point?: number; care?: number };
  pet?: GamePet;
  attendance?: AttendanceRecord;
  /** 오늘 광고 자리마다 이미 본 횟수 */
  adUsed?: Record<string, number>;
  /** 예약된 룰렛 확률 변경 */
  rouletteUpcoming?: RouletteOddsState['upcoming'];
}

/** 서버 시드와 같은 예시 문제 (20261225000001_daily_quiz.sql) */
const mockQuizzes: Record<QuizKind, QuizQuestion & { answerIndex: number; explanation: string }> = {
  daily: {
    id: 'mock-daily',
    category: '경제 상식',
    question: '우리나라 기준금리를\n정하는 곳은?',
    options: ['기획재정부', '한국은행', '금융위원회'],
    answerIndex: 1,
    explanation: '한국은행 금융통화위원회가 1년에 8번 기준금리를 정해요.',
    source: null,
    health: false,
  },
  brand: {
    id: 'mock-brand',
    category: '브랜드 퀴즈',
    question: '강아지에게 주면\n안 되는 과일은?',
    options: ['사과', '포도', '블루베리'],
    answerIndex: 1,
    explanation: '포도는 소량만 먹어도 강아지 신장에 해로울 수 있어요.',
    source: 'ASPCA 반려동물 독성 정보',
    health: true,
  },
};

/** 서버 RPC 거절과 같은 모양: 이유는 message, code 는 P0001 */
const rejection = (reason: string) => new ApiError(reason, 'P0001');

const mockPlacements: AdPlacement[] = [
  { placement: 'home_mission', providers: ['toss'], adUnitIds: {}, dailyCap: 10, rewardFood: 10, rewardPoints: 0 },
  { placement: 'roulette_extra', providers: ['toss'], adUnitIds: {}, dailyCap: 1, rewardFood: 0, rewardPoints: 0 },
  // 20261229000001_mission_box_placement.sql
  { placement: 'mission_box', providers: ['toss'], adUnitIds: {}, dailyCap: 5, rewardFood: 10, rewardPoints: 0 },
];

export function createMockApi({ clock = () => new Date(), onboarded = false, latency = 0, seedLedger = [], opening = {}, ...seed }: MockApiOptions = {}): Api {
  const ledger: MockLedgerRow[] = [...seedLedger];
  let attendance: AttendanceRecord = seed.attendance ?? emptyAttendanceRecord;
  let pet: GamePet | null = null;
  let agreedTypes: string[] = [];
  const waitlist = new Set<string>();
  const inquiries: { kind: InquiryKind; body: string; at: Date }[] = [];
  let affection: AffectionRecord = { points: 0, playsToday: 0, playedOn: null };
  const quizAnswers = new Map<string, { attempts: number; correct: boolean }>();
  const adClaims = new Map<string, AdClaimResult>();
  const adUsed = new Map<string, { day: Date; used: number }>();

  for (const [placement, used] of Object.entries(seed.adUsed ?? {})) adUsed.set(placement, { day: startOfDay(clock()), used });

  const wait = <T>(value: T): Promise<T> => (latency > 0 ? new Promise((r) => setTimeout(() => r(value), latency)) : Promise.resolve(value));
  const post = (currency: MockLedgerRow['currency'], delta: number, source: string, detail?: string) => {
    ledger.push({ currency, delta, source, created_at: clock().toISOString(), detail });
  };
  const balance = (currency: MockLedgerRow['currency']) => ledger.filter((r) => r.currency === currency).reduce((s, r) => s + r.delta, (currency === 'point' ? opening.point : opening.care) ?? 0);

  if (onboarded) {
    const now = clock();
    agreedTypes = Object.values(consentType);
    pet = seed.pet ?? { species: 'dog', totalFed: 1, adoptedAt: now, lastFedAt: now };
  }

  const notInMock = (name: string) => () => Promise.reject(new ApiError(`mock: ${name} 는 아직 없어요`, 'mock'));

  return {
    samples: {
      async post(points: number, source: string, detail?: string) {
        if (points < 0 && balance('point') + points < 0) throw rejection('insufficient_balance');
        post('point', points, source, detail);
        await wait(null);
      },
    },
    attendance: {
      status: () => wait(attendance),
      checkIn(protect = false) {
        const today = startOfDay(clock());
        const last = attendance.lastDay;
        if (last && isSameDay(last, today)) return Promise.reject(rejection('already_checked_in'));
        if (protect && !(last && attendance.streak >= 3)) return Promise.reject(rejection('cannot_protect'));
        const continued = last !== null && (isDayBefore(last, today) || protect);
        attendance = {
          streak: continued ? attendance.streak + 1 : 1,
          lastDay: today,
          lastProtectedOn: protect ? today : attendance.lastProtectedOn,
          monthDays: last && last.getMonth() === today.getMonth() ? attendance.monthDays + 1 : 1,
        };
        post('point', attendancePoints, 'attendance');
        post('care', attendanceFood, 'attendance');
        if (attendance.streak % attendanceCycle === 0) post('point', attendanceGiftPoints, 'attendance_box');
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
        if (count < 1 || count > balance('care')) throw rejection('insufficient_balance');
        post('care', -count, 'feed');
        if (pet) pet = { ...pet, totalFed: pet.totalFed + count, lastFedAt: clock() };
        return wait(balance('care'));
      },
      async play() {
        const now = clock();
        const same = affection.playedOn && isSameDay(affection.playedOn, now);
        if (same && affection.playsToday >= affectionDailyPlays) throw rejection('no_plays_left');
        affection = { points: affection.points + 1, playsToday: same ? affection.playsToday + 1 : 1, playedOn: startOfDay(now) };
        return wait(affection);
      },
      affection: () => wait(affection),
      startNext: notInMock('pet.startNext'),
    },

    quiz: {
      today(kind: QuizKind) {
        const q = mockQuizzes[kind];
        return wait({ id: q.id, category: q.category, question: q.question, options: q.options, source: q.source, health: q.health });
      },
      async submit(kind: QuizKind, choice: number) {
        const q = mockQuizzes[kind];
        const key = `${kind}:${startOfDay(clock()).toDateString()}`;
        const prev = quizAnswers.get(key) ?? { attempts: 0, correct: false };
        if (prev.correct || prev.attempts >= 2) throw rejection('already_answered');
        const correct = choice === q.answerIndex;
        const next = { attempts: prev.attempts + 1, correct };
        quizAnswers.set(key, next);
        if (correct) {
          post('point', quizPoints, 'quiz');
          post('care', quizFood, 'food:quiz');
        }
        const done = correct || next.attempts >= 2;
        return wait({ correct, attempts: next.attempts, answerIndex: done ? q.answerIndex : null, explanation: done ? q.explanation : null });
      },
      async reveal(kind: QuizKind) {
        const key = `${kind}:${startOfDay(clock()).toDateString()}`;
        const prev = quizAnswers.get(key);
        if (!prev || prev.attempts < 1) throw rejection('not_answered');
        quizAnswers.set(key, { ...prev, attempts: 2 });
        return wait({ answerIndex: mockQuizzes[kind].answerIndex, explanation: mockQuizzes[kind].explanation });
      },
    },

    rewards: {
      /** 서버 claim_food 와 같은 표: 종류마다 먹이 수와 하루 횟수. 남은 먹이를 돌려준다 */
      claimFood(kind) {
        const table: Record<string, [number, number]> = { quiz: [5, 2], today_box: [5, 1], steps: [3, 1], ad: [10, 10], mission_box: [10, 5] };
        const row = table[kind];
        if (!row) return Promise.reject(rejection('invalid_kind'));
        const today = startOfDay(clock());
        const used = ledger.filter((r) => r.source === `food:${kind}` && new Date(r.created_at) >= today).length;
        if (used >= row[1]) return Promise.reject(rejection('limit_reached'));
        post('care', row[0], `food:${kind}`);
        return wait(balance('care'));
      },
      claimMission: notInMock('rewards.claimMission'),
      openTodayBox: notInMock('rewards.openTodayBox'),
      rouletteOdds: () => wait({ odds: defaultRouletteOdds, upcoming: seed.rouletteUpcoming ?? null }),
      recentRouletteWins: () => wait([]),
    },

    ads: {
      placements: (channel: Channel) => wait(channel === 'toss' || channel === 'app' ? mockPlacements : []),
      async claim({ channel, placement, requestId }) {
        const done = adClaims.get(requestId);
        if (done) return wait(done);
        const config = mockPlacements.find((p) => p.placement === placement);
        if (!config) throw rejection('unknown_placement');
        const today = startOfDay(clock());
        const prev = adUsed.get(placement);
        const used = prev && isSameDay(prev.day, today) ? prev.used : 0;
        if (used >= config.dailyCap) throw rejection('limit_reached');
        adUsed.set(placement, { day: today, used: used + 1 });
        if (config.rewardFood > 0) post('care', config.rewardFood, `ad:${placement}`);
        // 광고 보너스 1~10P: 서버는 먹이만 주고 있어 예시 데이터(단독 앱)에서만 흉내 낸다
        const bonus = channel === 'app' && placement === 'home_mission' ? 1 + Math.floor(Math.random() * Math.random() * 10) : config.rewardPoints;
        if (bonus > 0) post('point', bonus, 'ad_bonus');
        const result: AdClaimResult = { food: config.rewardFood, pointsPending: bonus, used: used + 1, cap: config.dailyCap };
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
      forChannel: (channel: Channel) => wait({ rewards: true, redemption: channel === 'app', roulette: true, offerwall: channel === 'app', steps: channel === 'app' }),
    },

    redemption: {
      request: notInMock('redemption.request'),
      productIdByAppId: () => wait(null),
      history: () => wait([]),
    },

    inbox: {
      list: () => {
        const now = clock();
        const items: InboxItem[] = [
          { kind: 'pet', title: `${josa(speciesInfo((pet?.species ?? 'dog') as PetSpecies).petName, '가', '이')} 배고파해요`, body: '먹이를 주면 다시 기운을 차려요', at: new Date(now.getTime() - 2 * 3_600_000), route: '/pet' },
          { kind: 'exchange', title: '편의점 3천원권, 확인이 더 필요해요', body: '쓴 포인트는 돌려드렸어요. 고객센터에 문의해 주세요', at: new Date(now.getTime() - 27 * 3_600_000), route: '/coupons' },
          { kind: 'reward', title: '포인트가 곧 사라져요', body: '320P가 1월 31일에 사라져요. 사라지기 전에 바꿔 보세요', at: new Date(now.getTime() - 2 * 86_400_000), route: '/points' },
          { kind: 'notice', title: '광고 보너스 확률표를 공개해요', body: '광고 보너스 화면에서 언제든 볼 수 있어요', at: new Date(now.getTime() - 6 * 86_400_000), route: '/notices' },
        ];
        return wait(items);
      },
    },
    notices: {
      list: () =>
        wait([
          { kind: 'info', title: '덕분에를 시작했어요', body: '매일 출석하고 펫을 키우면서 포인트를 모아 보세요. 모은 포인트는 기프티콘으로 바꿀 수 있어요.', publishedAt: new Date(2026, 11, 1) },
          { kind: 'info', title: '광고 보너스 확률표를 공개해요', body: '광고 시청 후 받는 보너스 포인트의 확률을 광고 보너스 화면에서 언제든 볼 수 있어요.', publishedAt: new Date(2026, 11, 8) },
        ]),
    },
    waitlist: {
      joined: (feature: string) => wait(waitlist.has(feature)),
      async join(feature: string) {
        waitlist.add(feature);
        await wait(null);
      },
    },
    support: {
      async send(kind: InquiryKind, body: string) {
        if (!inquiryReady(body)) throw rejection('invalid_body');
        const today = startOfDay(clock()).getTime();
        if (inquiries.filter((q) => startOfDay(q.at).getTime() === today).length >= inquiryDailyLimit) throw rejection('too_many_inquiries');
        inquiries.push({ kind, body: body.trim(), at: clock() });
        await wait(null);
      },
    },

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
      async withdraw() {
        ledger.length = 0;
        pet = null;
        agreedTypes = [];
        await wait(null);
      },
    },
  };
}
