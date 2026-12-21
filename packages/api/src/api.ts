/**
 * 서버 호출 모음. Flutter: app/lib/features/(기능)/data/(이름)_repository.dart
 * 화면은 이 함수들만 부른다 (supabase-js 를 화면에서 직접 쓰지 않는다).
 * 쓰기(지급·차감·교환)는 전부 서버 RPC 이고, 테이블 직접 쓰기는 RLS 로 막혀 있다.
 */
import {
  attendanceRecordFromRow,
  parseDay,
  consentType,
  hasAllRequiredConsents,
  termsItems,
  termsVersion,
  pointTitles,
  rouletteOddsFromRows,
  type AttendanceRecord,
  type FoodKind,
  type AffectionRecord,
  type InboxItem,
  type InquiryKind,
  type WithdrawReason,
  type QuizKind,
  type QuizQuestion,
  type QuizVerdict,
  type InboxKind,
  type PointEntry,
  type RouletteOdd,
  type RouletteOddsState,
  type TermsItem,
} from '@dukbune/core';
import type { ApiClient } from './client';
import { unwrap } from './errors';
import type { Json } from './database.types';

/** 원장 source 를 내역에 보일 이름으로 */
export function ledgerTitle(source: string): string {
  switch (source) {
    case 'mission':
      return '미션 보상';
    case 'redemption':
      return pointTitles.exchange;
    case 'redemption_refund':
      return `${pointTitles.exchange} 취소`;
    case 'provider':
      return '광고·제휴 적립';
    case 'admin':
      return '운영 지급';
    case 'attendance':
      return pointTitles.attendance;
    case 'attendance_box':
      return pointTitles.attendanceBox;
    case 'quiz':
      return '퀴즈';
    case 'roulette':
      return '룰렛';
    case 'ad_bonus':
      return '광고 보너스';
    case 'offerwall':
      return '충전소';
    default:
      return '포인트 변동';
  }
}

export interface WalletSnapshot {
  points: number;
  pointsToday: number;
  food: number;
  foodToday: number;
  /** 포인트 내역 (최근 것이 앞) */
  history: PointEntry[];
  monthEarned: number;
  monthSpent: number;
  /** 오늘 먹이를 준 시각 (밥 시간 판정) */
  feedTimesToday: Date[];
  /** 오늘 먹인 먹이 수 */
  fedToday: number;
  /** 어제 먹인 먹이 수. 읽은 기록이 어제를 다 담지 못하면 null (틀린 비교를 보여 주지 않는다) */
  fedYesterday: number | null;
  /** 오늘 상자(오늘 할 일 4칸을 다 하면 여는 상자)를 열었는지. 서버 claim_food('today_box') 기록으로 본다 */
  todayBoxOpened: boolean;
}

export function walletFromRows(input: {
  wallets: readonly { currency: string; balance: number }[];
  ledger: readonly { currency: string; delta: number; source: string; created_at: string; detail?: string }[];
  month: readonly { delta: number }[];
  now: Date;
  /** 기록을 이만큼만 읽었다 */
  limit?: number;
}): WalletSnapshot {
  const balance = (currency: string) => input.wallets.filter((w) => w.currency === currency).reduce((s, w) => s + w.balance, 0);
  const today = new Date(input.now.getFullYear(), input.now.getMonth(), input.now.getDate());
  const yesterday = new Date(input.now.getFullYear(), input.now.getMonth(), input.now.getDate() - 1);
  // 기록이 잘렸으면 그저께 것까지 읽혔을 때만 어제를 다 읽은 것이다
  const coversYesterday = !input.limit || input.ledger.length < input.limit || input.ledger.some((r) => new Date(r.created_at) < yesterday);
  let fedYesterday = 0;
  let pointsToday = 0;
  let foodToday = 0;
  let fedToday = 0;
  let todayBoxOpened = false;
  const feedTimesToday: Date[] = [];
  const history: PointEntry[] = [];
  for (const row of input.ledger) {
    const at = new Date(row.created_at);
    const isToday = at >= today;
    if (row.currency === 'point') {
      history.push({ at, title: ledgerTitle(row.source), detail: row.detail, points: row.delta });
      if (isToday && row.delta > 0) pointsToday += row.delta;
    } else if (row.currency === 'care') {
      if (isToday && row.delta > 0) foodToday += row.delta;
      if (isToday && row.source === 'food:today_box') todayBoxOpened = true;
      if (isToday && row.delta < 0 && row.source === 'feed') {
        fedToday -= row.delta;
        feedTimesToday.push(at);
      }
      if (!isToday && at >= yesterday && row.delta < 0 && row.source === 'feed') fedYesterday -= row.delta;
    }
  }
  history.sort((a, b) => b.at.getTime() - a.at.getTime());
  return {
    points: balance('point'),
    pointsToday,
    food: balance('care'),
    foodToday,
    history,
    monthEarned: input.month.filter((r) => r.delta > 0).reduce((s, r) => s + r.delta, 0),
    monthSpent: input.month.filter((r) => r.delta < 0).reduce((s, r) => s - r.delta, 0),
    feedTimesToday,
    fedToday,
    fedYesterday: coversYesterday ? fedYesterday : null,
    todayBoxOpened,
  };
}

/** 준비 중인 기능 (DB feature_waitlist.feature) */
export type WaitlistFeature = 'shopping_cashback';

export interface Notice {
  kind: string;
  title: string;
  body: string;
  publishedAt: Date;
}

export interface GamePet {
  species: string;
  totalFed: number;
  adoptedAt: Date;
  lastFedAt: Date | null;
}

export interface RedemptionRecord {
  id: string;
  /** 앱 상품 id. 운영 테스트 상품처럼 앱 상품이 아니면 목록에서 뺀다 */
  appId: string;
  /** reserved · requested · unknown: 발송 준비 중 / succeeded: 발급 / failed: 포인트 돌려줌 */
  status: string;
  createdAt: Date;
  providerRef: string | null;
}

const inboxKinds: readonly InboxKind[] = ['pet', 'reward', 'exchange', 'notice'];

export type Channel = 'toss' | 'app';

/** 광고 자리 설정 (서버 ad_placements) */
export interface AdPlacement {
  placement: string;
  /** 띄울 광고 회사 순서. 앞 회사가 실패하면 다음 회사 */
  providers: string[];
  adUnitIds: Record<string, string>;
  dailyCap: number;
  rewardFood: number;
  /** 광고사 서버 확인 뒤에만 주는 포인트 */
  rewardPoints: number;
}

interface AdPlacementRow {
  placement: string;
  providers: string[];
  ad_unit_ids: Record<string, string> | null;
  daily_cap: number;
  reward_food: number;
  reward_points: number;
}

export interface AdClaimResult {
  food: number;
  /** 광고사 확인 뒤 받을 포인트 */
  pointsPending: number;
  /** 오늘 이 자리에서 쓴 횟수 */
  used: number;
  cap: number;
}

/** 기능 스위치 줄을 채널 기준으로 고른다: 채널 줄이 있으면 그 값, 없으면 'all' 줄 */
export function resolveFlags(rows: readonly { key: string; channel?: string; enabled: boolean }[], channel: Channel): Record<string, boolean> {
  const out: Record<string, boolean> = {};
  for (const r of rows) if ((r.channel ?? 'all') === 'all') out[r.key] = r.enabled;
  for (const r of rows) if (r.channel === channel) out[r.key] = r.enabled;
  return out;
}

function affectionFromRow(row: { points: number; plays_today: number; played_on: string | null } | null): AffectionRecord {
  return row ? { points: row.points, playsToday: row.plays_today, playedOn: row.played_on ? parseDay(row.played_on) : null } : { points: 0, playsToday: 0, playedOn: null };
}

/** 서버 하루 기준(Asia/Seoul) 날짜 'YYYY-MM-DD' */
export function seoulDay(at: Date): string {
  const kstOffsetMs = 9 * 60 * 60 * 1000;
  return new Date(at.getTime() + kstOffsetMs).toISOString().slice(0, 10);
}

function countBy(keys: readonly string[]): Record<string, number> {
  const out: Record<string, number> = {};
  for (const k of keys) out[k] = (out[k] ?? 0) + 1;
  return out;
}

/** 내역은 최근 이만큼만 읽는다 (데이터 전송량 절약) */
export const walletHistoryLimit = 100;
const walletMonthLimit = 2000;
const redemptionHistoryLimit = 50;

export function createApi(client: ApiClient, clock: () => Date = () => new Date()) {
  const rpc = async <T = unknown>(name: string, args?: Record<string, unknown>): Promise<T> =>
    // 이름·인자는 generated 타입으로 각 함수에서 좁힌다
    unwrap(await client.rpc(name as never, args as never)) as T;

  return {
    attendance: {
      async status(): Promise<AttendanceRecord> {
        const row = unwrap(await client.from('attendance_status').select('streak, last_day, last_protected_on, month_days').maybeSingle());
        return attendanceRecordFromRow(row ?? {});
      },
      /** 출석. protect: 광고 보고 어제 끊긴 연속을 잇는다. 포인트·먹이는 서버가 함께 준다 */
      async checkIn(protect = false): Promise<AttendanceRecord> {
        const rows = await rpc<{ streak: number; last_day: string; last_protected_on: string; month_days: number }[]>('check_in', { p_protect: protect });
        return attendanceRecordFromRow(rows[0] ?? {});
      },
    },

    wallet: {
      async snapshot(): Promise<WalletSnapshot> {
        const now = clock();
        const monthStart = new Date(now.getFullYear(), now.getMonth(), 1).toISOString();
        const [wallets, ledger, month] = await Promise.all([
          client.from('wallets').select('currency, balance'),
          client.from('wallet_ledger').select('currency, delta, source, created_at').order('created_at', { ascending: false }).limit(walletHistoryLimit),
          client.from('wallet_ledger').select('delta').eq('currency', 'point').gte('created_at', monthStart).limit(walletMonthLimit),
        ]);
        return walletFromRows({ wallets: unwrap(wallets), ledger: unwrap(ledger), month: unwrap(month), now, limit: walletHistoryLimit });
      },
      /** 지금까지 모은 포인트 (MY 기록) */
      myEarnedPoints: () => rpc<number>('my_earned_points'),
    },

    pet: {
      async current(): Promise<GamePet | null> {
        const row = unwrap(await client.from('game_pets').select('species, total_fed, adopted_at, last_fed_at').maybeSingle());
        return row
          ? { species: row.species, totalFed: row.total_fed, adoptedAt: new Date(row.adopted_at), lastFedAt: row.last_fed_at ? new Date(row.last_fed_at) : null }
          : null;
      },
      choose: (species: string) => rpc('choose_pet', { p_species: species }),
      /** 온보딩 첫 먹이 */
      welcomeFeed: () => rpc('welcome_feed'),
      /** 먹이 주기. requestId 는 누를 때 한 번 만들고 재시도에도 같은 값을 보낸다. 남은 먹이를 돌려준다 */
      feed: (count: number, requestId: string) => rpc<number>('feed_pet', { p_count: count, p_request: requestId }),
      /** 놀아주기 (하루 5번, 넘으면 no_plays_left). 보상은 없다 */
      async play(): Promise<AffectionRecord> {
        const row = (await rpc<{ played_on: string; plays_today: number; points: number }[]>('play_with_pet'))[0];
        return affectionFromRow(row ?? null);
      },
      async affection(): Promise<AffectionRecord> {
        const row = unwrap(await client.from('pet_affection').select('points, plays_today, played_on').maybeSingle());
        return affectionFromRow(row);
      },
      startNext: (species: string, affectionTitle?: string) => rpc('start_next_pet', { p_species: species, p_affection_title: affectionTitle }),
    },

    quiz: {
      /** 오늘 문제 (정답은 오지 않는다). 없으면 null */
      async today(kind: QuizKind): Promise<QuizQuestion | null> {
        const q = await rpc<{ id: string; category: string; question: string; options: string[]; source: string | null; health: boolean } | null>('today_quiz', { p_kind: kind });
        return q ? { id: q.id, category: q.category, question: q.question, options: q.options, source: q.source ?? null, health: q.health } : null;
      },
      /** 채점. 맞히면 서버가 1P·먹이 5개를 준다. 이미 끝났으면 already_answered */
      async submit(kind: QuizKind, choice: number): Promise<QuizVerdict> {
        const r = await rpc<{ correct: boolean; attempts: number; answer_index?: number; explanation?: string }>('submit_quiz', { p_kind: kind, p_choice: choice });
        return { correct: r.correct, attempts: r.attempts, answerIndex: r.answer_index ?? null, explanation: r.explanation ?? null };
      },
      /** 한 번 틀린 뒤 정답 보기 (다시 풀 기회는 사라진다) */
      async reveal(kind: QuizKind): Promise<{ answerIndex: number; explanation: string }> {
        const r = await rpc<{ answer_index: number; explanation: string }>('reveal_quiz', { p_kind: kind });
        return { answerIndex: r.answer_index, explanation: r.explanation };
      },
    },

    rewards: {
      /** 하루 한도 안에서 먹이를 받는다. 받은 개수를 돌려준다 */
      claimFood: (kind: FoodKind) => rpc<number>('claim_food', { p_kind: kind }),
      claimMission: (missionId: string) => rpc<Json>('claim_mission', { p_mission_id: missionId }),
      openTodayBox: () => rpc<string>('open_today_box'),
      async rouletteOdds(): Promise<RouletteOddsState> {
        const rows = unwrap(await client.from('roulette_odds_schedule').select('effective_from, odds').order('effective_from', { ascending: false }).limit(10));
        return rouletteOddsFromRows(
          rows.map((r) => ({ effective_from: r.effective_from, odds: r.odds as unknown as RouletteOdd[] })),
          clock(),
        );
      },
      recentRouletteWins: (minPoints?: number) => rpc<{ points: number; won_at: string }[]>('recent_roulette_wins', { p_min_points: minPoints }),
    },

    ads: {
      /** 이 채널의 켜진 광고 자리. 앱이 켜질 때 한 번 받아 둔다 (20261226000001_ad_placements.sql) */
      async placements(channel: Channel): Promise<AdPlacement[]> {
        const rows = unwrap(
          await client
            .from('ad_placements' as never)
            .select('placement, providers, ad_unit_ids, daily_cap, reward_food, reward_points')
            .eq('channel', channel),
        ) as unknown as AdPlacementRow[];
        return rows.map((r) => ({
          placement: r.placement,
          providers: r.providers,
          adUnitIds: r.ad_unit_ids ?? {},
          dailyCap: r.daily_cap,
          rewardFood: r.reward_food,
          rewardPoints: r.reward_points,
        }));
      },
      /**
       * 광고를 끝까지 봤다고 알린다. 하루 횟수는 서버가 센다 (넘으면 limit_reached).
       * requestId 는 광고를 띄우기 전에 한 번 만들고 재시도에도 같은 값을 보낸다.
       */
      async claim(input: { channel: Channel; placement: string; requestId: string; provider?: string; token?: string }): Promise<AdClaimResult> {
        const r = await rpc<{ food: number; points_pending: number; used: number; cap: number }>('claim_ad_reward', {
          p_channel: input.channel,
          p_placement: input.placement,
          p_request: input.requestId,
          p_provider: input.provider,
          p_token: input.token,
        });
        return { food: r.food, pointsPending: r.points_pending, used: r.used, cap: r.cap };
      },
      /** 오늘(한국 날짜) 자리마다 본 횟수. 서버가 세는 ad_rewards 를 그대로 읽는다 */
      async usedToday(channel: Channel): Promise<Record<string, number>> {
        const rows = unwrap(
          await client
            .from('ad_rewards' as never)
            .select('placement')
            .eq('channel', channel)
            .eq('reward_day', seoulDay(clock())),
        ) as unknown as { placement: string }[];
        return countBy(rows.map((r) => r.placement));
      },
    },

    flags: {
      /** 이 채널에서 켜진 기능 (채널 줄이 있으면 그 값, 없으면 'all' 줄) */
      async forChannel(channel: Channel): Promise<Record<string, boolean>> {
        const rows = unwrap(await client.from('feature_flags').select('*')) as unknown as { key: string; channel?: string; enabled: boolean }[];
        return resolveFlags(rows, channel);
      },
    },

    redemption: {
      /** 교환 신청. idempotencyKey 는 버튼을 누를 때 한 번 만들고 재시도에도 같은 값을 보낸다 */
      async request(productId: string, idempotencyKey: string): Promise<string> {
        const result = await rpc<{ redemption_id: string }>('request_redemption', { p_product_id: productId, p_idempotency_key: idempotencyKey });
        return result.redemption_id;
      },
      async productIdByAppId(appId: string): Promise<string | null> {
        const row = unwrap(await client.from('reward_products').select('id').eq('app_id', appId).maybeSingle());
        return row?.id ?? null;
      },
      async history(): Promise<RedemptionRecord[]> {
        const rows = unwrap(
          await client.from('redemptions').select('id, status, provider_ref, created_at, reward_products(app_id)').order('created_at', { ascending: false }).limit(redemptionHistoryLimit),
        );
        return rows.flatMap((r) => {
          const appId = (r.reward_products as { app_id: string | null } | null)?.app_id;
          return appId ? [{ id: r.id, appId, status: r.status, createdAt: new Date(r.created_at), providerRef: r.provider_ref }] : [];
        });
      },
    },

    inbox: {
      async list(): Promise<InboxItem[]> {
        const rows = unwrap(await client.from('inbox_items').select('kind, title, body, route, created_at').order('created_at', { ascending: false }).limit(100));
        return rows.flatMap((r) =>
          inboxKinds.includes(r.kind as InboxKind)
            ? [{ kind: r.kind as InboxKind, title: r.title, body: r.body, at: new Date(r.created_at), route: r.route ?? undefined }]
            : [],
        );
      },
    },

    notices: {
      async list(): Promise<Notice[]> {
        const rows = unwrap(await client.from('notices').select('kind, title, body, published_at').order('published_at', { ascending: false }).limit(50));
        return rows.map((r) => ({ kind: r.kind, title: r.title, body: r.body, publishedAt: new Date(r.published_at) }));
      },
    },

    waitlist: {
      /** "되면 알려주세요"를 이미 눌렀는지 (RLS 가 자기 신청만 보여 준다) */
      joined: async (feature: WaitlistFeature): Promise<boolean> => unwrap(await client.from('feature_waitlist').select('feature').eq('feature', feature)).length > 0,
      /** 신청. 한 사람은 한 번으로 센다 */
      async join(feature: WaitlistFeature): Promise<void> {
        const user = unwrap(await client.from('users').select('id').single());
        unwrap(await client.from('feature_waitlist').upsert({ user_id: user.id, feature }, { onConflict: 'user_id,feature', ignoreDuplicates: true }));
      },
    },

    support: {
      /** 1:1 문의. 답변은 알림함으로 간다. 하루 10번 넘으면 서버가 too_many_inquiries 로 막는다 */
      async send(kind: InquiryKind, body: string): Promise<void> {
        const user = unwrap(await client.from('users').select('id').single());
        unwrap(await client.from('support_inquiries').insert({ user_id: user.id, kind, body: body.trim() }));
      },
    },

    consents: {
      /** 약관 동의 기록. 선택 항목도 동의하지 않았다는 기록을 남긴다 */
      async save(agreed: ReadonlySet<TermsItem>): Promise<void> {
        // RLS 가 자기 회원 행만 보여 주므로 한 줄만 나온다
        const user = unwrap(await client.from('users').select('id').single());
        unwrap(
          await client.from('consents').insert(
            termsItems.map((t) => ({ user_id: user.id, consent_type: consentType[t.id], version: termsVersion, agreed: agreed.has(t.id) })),
          ),
        );
      },
      /** 필수 항목 동의가 있으면 온보딩을 마친 회원으로 본다 */
      async hasRequired(): Promise<boolean> {
        const rows = unwrap(await client.from('consents').select('consent_type').eq('agreed', true));
        return hasAllRequiredConsents(rows.map((r) => r.consent_type));
      },
    },

    profile: {
      setBirthYear: (year: number) => rpc('set_birth_year', { p_year: year }),
      setRealPet: (kind: string, name?: string) => rpc('set_real_pet', { p_kind: kind, p_name: name }),
      /** 탈퇴. 포인트·기프티콘·펫이 모두 사라진다 (되돌릴 수 없다) */
      withdraw: (reason?: WithdrawReason) => rpc('withdraw', { p_reason: reason }),
    },
  };
}

export type Api = ReturnType<typeof createApi> & {
  /** 가짜 API 에만 있다: 서버가 없는 예시 화면(룰렛·교환)이 포인트를 넣고 뺀다 */
  samples?: { post(points: number, source: string, detail?: string): Promise<void> };
};
