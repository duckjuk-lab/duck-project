/**
 * 화면이 쓰는 서버 데이터 훅. 읽기는 useQuery, 지급은 useMutation 뒤 관련 키를 무효화한다.
 * 지급 금액·한도는 서버가 정하고, 화면은 서버가 돌려준 값만 보인다.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { isRejected, queryKeys, type GamePet, type WaitlistFeature, type WalletSnapshot } from '@dukbune/api';
import { attendanceFromRecord, defaultRouletteOdds, emptyAttendanceRecord, newRequestId, rouletteJackpot, type TermsItem } from '@dukbune/core';
import { usePlatform, type StorageService } from '@dukbune/platform';
import { useApi, useClock } from './api';

const resendDelayMs = 1000;

/** 연결이 끊겼으면 한 번 더 보낸다. 서버가 요청 id 로 한 번만 처리하는 요청에만 쓴다 */
async function sendTwice<T>(send: () => Promise<T>): Promise<T> {
  try {
    return await send();
  } catch (e) {
    if (isRejected(e)) throw e;
    await new Promise<void>((r) => setTimeout(() => r(), resendDelayMs));
    return send();
  }
}

export function useOnboarded() {
  const api = useApi();
  return useQuery({ queryKey: queryKeys.consents, queryFn: () => api.consents.hasRequired() });
}

export function useAttendance() {
  const api = useApi();
  const clock = useClock();
  const query = useQuery({ queryKey: queryKeys.attendance, queryFn: () => api.attendance.status() });
  return { ...query, state: attendanceFromRecord(query.data ?? emptyAttendanceRecord, clock()) };
}

export function useWallet() {
  const api = useApi();
  return useQuery({ queryKey: queryKeys.wallet, queryFn: () => api.wallet.snapshot() });
}

export function usePet() {
  const api = useApi();
  return useQuery({ queryKey: queryKeys.pet, queryFn: () => api.pet.current() });
}

export function useFlags() {
  const api = useApi();
  const { channel } = usePlatform();
  return useQuery({ queryKey: queryKeys.flags(channel), queryFn: () => api.flags.forChannel(channel) });
}

export function useAdPlacements() {
  const api = useApi();
  const { channel } = usePlatform();
  return useQuery({ queryKey: queryKeys.adPlacements(channel), queryFn: () => api.ads.placements(channel), staleTime: Infinity });
}

export function useCheckIn() {
  const api = useApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (protect: boolean = false) => api.attendance.checkIn(protect),
    onSuccess: (record) => {
      qc.setQueryData(queryKeys.attendance, record);
      void qc.invalidateQueries({ queryKey: queryKeys.wallet });
    },
    // 답만 못 받고 서버에는 남았을 수 있다 ('이미 출석함' 포함): 서버 기록을 다시 읽는다
    onError: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.attendance });
      void qc.invalidateQueries({ queryKey: queryKeys.wallet });
    },
  });
}

export function useFeed() {
  const api = useApi();
  const qc = useQueryClient();
  const clock = useClock();
  return useMutation({
    mutationFn: (count: number) => {
      const requestId = newRequestId();
      return sendTwice(() => api.pet.feed(count, requestId));
    },
    // 다시 읽는 동안 숫자가 되돌아갔다 오지 않게 먼저 맞춰 둔다
    onSuccess: (foodLeft, count) => {
      const at = clock();
      qc.setQueryData<WalletSnapshot>(queryKeys.wallet, (w) => w && { ...w, food: foodLeft, fedToday: w.fedToday + count, feedTimesToday: [...w.feedTimesToday, at] });
      qc.setQueryData<GamePet | null>(queryKeys.pet, (p) => p && { ...p, totalFed: p.totalFed + count, lastFedAt: at });
    },
    onSettled: () => {
      void qc.invalidateQueries({ queryKey: queryKeys.pet });
      void qc.invalidateQueries({ queryKey: queryKeys.wallet });
    },
  });
}

export type WatchAdOutcome = { kind: 'rewarded'; food: number; pointsPending: number; used: number; cap: number } | { kind: 'not_rewarded'; reason?: 'not_loaded' | 'closed_early' | 'unavailable' };

/** 광고는 끝까지 봤는데 연결이 끊겨 보상을 못 받았다. 다음에 누르면 광고 없이 다시 받는다 */
export class UnclaimedRewardError extends Error {}

const unclaimedKey = (placement: string) => `adUnclaimed:${placement}`;

/**
 * 보상형 광고: 플랫폼이 광고를 띄우고, 끝까지 봤을 때만 서버에 보상을 요청한다.
 * 요청 id 는 광고를 띄우기 전에 한 번 만들어 재시도에도 같은 값을 보낸다.
 * 다 본 광고는 보상을 받을 때까지 기기에 적어 둔다 (앱을 껐다 켜도 받을 수 있게).
 */
/** 홈·혜택의 '광고 보고 먹이 받기' 자리 (하루 횟수를 함께 센다) */
export const snackAdPlacement = 'home_mission';

export function useWatchAd(placement: string) {
  const api = useApi();
  const platform = usePlatform();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (): Promise<WatchAdOutcome> => {
      const key = unclaimedKey(placement);
      let watched = await readUnclaimed(platform.storage, key);
      if (!watched) {
        const requestId = newRequestId();
        const shown = await platform.ads.showRewarded(placement);
        if (!shown.rewarded) return { kind: 'not_rewarded', reason: shown.reason };
        watched = { requestId, token: shown.token };
        await platform.storage.setItem(key, JSON.stringify(watched)).catch(() => undefined);
      }
      const { requestId, token } = watched;
      try {
        const r = await sendTwice(() => api.ads.claim({ channel: platform.channel, placement, requestId, token }));
        await platform.storage.removeItem(key).catch(() => undefined);
        return { kind: 'rewarded', ...r };
      } catch (e) {
        if (!isRejected(e)) throw new UnclaimedRewardError();
        await platform.storage.removeItem(key).catch(() => undefined);
        throw e;
      }
    },
    onSuccess: (r) => {
      if (r.kind === 'rewarded') {
        qc.setQueryData<Record<string, number>>(queryKeys.adUsed(platform.channel), (prev) => ({ ...prev, [placement]: r.used }));
        void qc.invalidateQueries({ queryKey: queryKeys.wallet });
      }
      if (r.kind === 'not_rewarded' && r.reason === 'unavailable') qc.setQueryData(queryKeys.adAvailable(platform.channel, placement), false);
    },
  });
}

/**
 * 이 광고 자리를 보여 줘도 되는지. false 면 광고 버튼을 숨긴다 (토스: 자연 유입 500명 전 에러 1005).
 * 확인하는 동안은 숨겨 둔다 (보여 줬다 사라지지 않게).
 */
export function useAdAvailable(placement: string): boolean {
  const platform = usePlatform();
  const { data } = useQuery({ queryKey: queryKeys.adAvailable(platform.channel, placement), queryFn: () => platform.ads.isAvailable(placement).catch(() => true), staleTime: Infinity });
  return data === true;
}

async function readUnclaimed(storage: StorageService, key: string): Promise<{ requestId: string; token?: string } | null> {
  try {
    const raw = await storage.getItem(key);
    return raw ? (JSON.parse(raw) as { requestId: string; token?: string }) : null;
  } catch {
    return null;
  }
}

/** 광고 보상이 오류로 끝났을 때 안내 */
export function adErrorMessage(e: unknown): string {
  return e instanceof UnclaimedRewardError ? '연결이 끊겨 먹이를 아직 못 받았어요. 다시 누르면 광고 없이 받아요' : '지금은 광고를 볼 수 없어요. 잠시 뒤 다시 해 주세요';
}

/** 광고를 못 받았을 때 안내 */
export function adMissMessage(reason: 'not_loaded' | 'closed_early' | 'unavailable' | undefined): string {
  if (reason === 'closed_early') return '광고를 끝까지 보면 먹이를 받아요';
  return reason === 'unavailable' ? '지금은 광고를 볼 수 없어요. 잠시 뒤 다시 해 주세요' : '광고를 불러오지 못했어요. 잠시 뒤 다시 해 볼까요?';
}

/** 오늘 광고 자리마다 본 횟수 (서버가 센 값) */
export function useAdUsed(placement: string): number {
  const api = useApi();
  const { channel } = usePlatform();
  const { data } = useQuery({ queryKey: queryKeys.adUsed(channel), queryFn: () => api.ads.usedToday(channel) });
  return data?.[placement] ?? 0;
}

export function useSaveOnboarding() {
  const api = useApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (input: { agreed: ReadonlySet<TermsItem>; birthYear: number | null; guardian: string | null; realPetName: string }) => {
      if (input.birthYear !== null) await api.profile.setBirthYear(input.birthYear);
      if (input.guardian !== null) {
        const name = input.guardian === 'none' ? undefined : input.realPetName.trim() || undefined;
        await api.profile.setRealPet(input.guardian, name);
      }
      await api.consents.save(input.agreed);
      // 첫 포인트 화면이 약속한 첫 출석. 포인트·먹이는 서버가 준다 (하루 한 번이라 다시 눌러도 한 번만).
      // 출석이 실패해도 가입은 끝난 것이라 막지 않는다: 홈에서 '출석하기'로 다시 할 수 있다
      return api.attendance.checkIn(false).catch(() => null);
    },
    onSuccess: (record) => {
      qc.setQueryData(queryKeys.consents, true);
      if (record) qc.setQueryData(queryKeys.attendance, record);
      void qc.invalidateQueries({ queryKey: queryKeys.wallet });
    },
  });
}

/**
 * 예시(가짜 API)에서만 포인트를 넣고 뺀다. 끝나면 지갑을 다시 읽어 모든 화면의 숫자를 맞춘다.
 * 진짜 서버에 붙은 앱에서는 null
 */
export function useSamplePost() {
  const { samples } = useApi();
  const qc = useQueryClient();
  if (!samples) return null;
  return async (points: number, source: string, detail?: string) => {
    await samples.post(points, source, detail);
    void qc.invalidateQueries({ queryKey: queryKeys.wallet });
  };
}

export function useAffection() {
  const api = useApi();
  return useQuery({ queryKey: queryKeys.affection, queryFn: () => api.pet.affection() });
}

/** 놀아주기. 하루 횟수는 서버가 센다 */
export function usePlay() {
  const api = useApi();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: () => api.pet.play(),
    onSuccess: (record) => qc.setQueryData(queryKeys.affection, record),
  });
}

export function useInbox() {
  const api = useApi();
  return useQuery({ queryKey: queryKeys.inbox, queryFn: () => api.inbox.list() });
}

export function useNotices() {
  const api = useApi();
  return useQuery({ queryKey: queryKeys.notices, queryFn: () => api.notices.list() });
}

/** 간식 광고가 포인트도 주는지. 진짜 서버는 광고 배치 설정(reward_points)을 따른다: 안 주는 포인트를 준다고 적지 않는다 */
export function useAdGivesPoints(): boolean {
  const { samples } = useApi();
  const { data } = useAdPlacements();
  return !!samples || (data?.find((p) => p.placement === snackAdPlacement)?.rewardPoints ?? 0) > 0;
}

/** 지금 룰렛 확률과 예약된 변경. 읽기 전이나 못 읽으면 기본 확률 */
export function useRouletteOdds() {
  const api = useApi();
  const { data } = useQuery({ queryKey: queryKeys.rouletteOdds, queryFn: () => api.rewards.rouletteOdds() });
  return data ?? { odds: defaultRouletteOdds, upcoming: null };
}

/** 룰렛 최근 큰 당첨 (서버에 남은 실제 기록만) */
export function useRouletteWins() {
  const api = useApi();
  const { data } = useQuery({ queryKey: queryKeys.rouletteWins, queryFn: () => api.rewards.recentRouletteWins(rouletteJackpot) });
  return data ?? [];
}

/** 준비 중인 기능 "되면 알려주세요" (확정안 3-3) */
export function useWaitlist(feature: WaitlistFeature) {
  const api = useApi();
  const qc = useQueryClient();
  const key = queryKeys.waitlist(feature);
  const { data } = useQuery({ queryKey: key, queryFn: () => api.waitlist.joined(feature) });
  const join = useMutation({ mutationFn: () => api.waitlist.join(feature), onSuccess: () => qc.setQueryData(key, true) });
  return { joined: data === true, join };
}

/** 지금까지 모은 포인트 (MY 기록) */
export function useEarnedPoints() {
  const api = useApi();
  return useQuery({ queryKey: queryKeys.earnedPoints, queryFn: () => api.wallet.myEarnedPoints() });
}
