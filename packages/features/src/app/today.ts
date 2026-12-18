import { useEffect } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { queryKeys, rejectReason } from '@dukbune/api';
import {
  boxArrivalStorageKey,
  boxToAnnounce,
  canOpenTodayBox,
  decodeOpenedBoxes,
  earnedBoxes,
  emptyPetNewsLog,
  mealsFedToday,
  missionBoxStorageKey,
  openedBoxes,
  petNewsCandidates,
  pickPetNews,
  quizDone,
  recordPetNews,
  todayTasks,
  type BoxSource,
  type PetNewsLog,
  type PetSpecies,
} from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { useApi, useClock } from './api';
import { useQuiz } from './quiz';
import { useAdAvailable, useAdUsed, useAttendance, usePet, useWallet, useWatchAd } from './server';

/** 미션 상자 광고 자리 (20261229000001_mission_box_placement.sql). 간식 광고와 따로 센다 */
export const missionBoxPlacement = 'mission_box';

/**
 * 오늘 할 일 4칸 · 미션 상자 · 오늘 상자. Flutter: features/today, rewards/application/mission_box.dart
 * - 미션(출석·밥 시간·퀴즈)을 하면 상자가 생기고, 보상형 광고 1번을 보면 열린다. 몇 개 열었는지는 서버가 센다.
 * - 어느 상자를 열었는지는 기기에 하루 단위로 둔다 (퀴즈 화면 상태와 같은 방식).
 * - 상자 보상은 먹이만 (미니앱 광고 정책 ①). 오늘 상자는 claim_food('today_box') 먹이 5개.
 */
export function useToday() {
  const clock = useClock();
  const now = clock();
  const { storage } = usePlatform();
  const api = useApi();
  const qc = useQueryClient();
  const attendance = useAttendance();
  const wallet = useWallet();
  const quiz = useQuiz('daily');
  const boxesAvailable = useAdAvailable(missionBoxPlacement);
  const serverOpened = useAdUsed(missionBoxPlacement);
  const watchAd = useWatchAd(missionBoxPlacement);

  const key = missionBoxStorageKey(now);
  const storedKey = ['today', 'boxes', key] as const;
  const stored = useQuery({ queryKey: storedKey, queryFn: async () => decodeOpenedBoxes(await storage.getItem(key)), staleTime: Infinity });

  const arrivalKey = boxArrivalStorageKey(now);
  const arrivalQueryKey = ['today', 'arrivals', arrivalKey] as const;
  const announced = useQuery({ queryKey: arrivalQueryKey, queryFn: async () => decodeOpenedBoxes(await storage.getItem(arrivalKey)), staleTime: Infinity });

  const progress = {
    attendedToday: attendance.state.attendedToday,
    mealsToday: mealsFedToday(wallet.data?.feedTimesToday ?? [], now),
    quizDone: quizDone(quiz.state),
  };
  const earned = earnedBoxes(progress);
  const opened = openedBoxes(earned, stored.data ?? new Set(), serverOpened);
  const unopened = earned.filter((b) => !opened.has(b));
  const tasks = todayTasks(progress, opened.size, boxesAvailable);
  const todayBoxOpened = wallet.data?.todayBoxOpened ?? false;

  /** 미션을 한 뒤 "상자가 도착했어요" 로 알릴 상자 (광고를 낼 수 있을 때, 상자마다 한 번) */
  const arrival = boxesAvailable && announced.data ? boxToAnnounce(unopened, announced.data) : null;
  /** 지금 안 연 상자를 모두 알린 것으로 적는다 (여러 개가 한꺼번에 와도 시트는 한 번) */
  const markAnnounced = async () => {
    const next = new Set([...(announced.data ?? []), ...unopened]);
    qc.setQueryData(arrivalQueryKey, next);
    await storage.setItem(arrivalKey, JSON.stringify([...next]));
  };

  /** 상자 하나 열기: 광고를 끝까지 보면 연 것으로 적는다. 먹이는 서버가 광고 보상으로 준다 */
  const openBox = useMutation({
    mutationFn: async (source: BoxSource) => {
      const r = await watchAd.mutateAsync();
      if (r.kind === 'rewarded') {
        const next = new Set(opened).add(source);
        qc.setQueryData(storedKey, next);
        await storage.setItem(key, JSON.stringify([...next]));
      }
      return r;
    },
  });

  const openTodayBox = useMutation({
    mutationFn: async () => {
      try {
        await api.rewards.claimFood('today_box');
      } catch (e) {
        // 이미 받았으면 연 것으로 보여 준다
        if (rejectReason(e) !== 'limit_reached') throw e;
      }
    },
    onSettled: () => qc.invalidateQueries({ queryKey: queryKeys.wallet }),
  });

  return {
    tasks,
    done: tasks.filter((t) => t.done).length,
    earned,
    opened,
    unopened,
    boxesAvailable,
    todayBoxOpened,
    canOpenTodayBox: canOpenTodayBox(tasks, todayBoxOpened),
    arrival,
    markAnnounced,
    openBox,
    openTodayBox,
  };
}

const petNewsKey = 'petNewsLog';

/** 펫이 먼저 거는 오늘의 한 줄 (홈·펫 탭이 같은 줄을 쓴다). 보여 준 문구는 기기에 적어 같은 날 다시 안 나온다 */
export function usePetNews(today: { done: number; todayBoxOpened: boolean }): string | null {
  const clock = useClock();
  const { storage } = usePlatform();
  const qc = useQueryClient();
  const pet = usePet();
  const wallet = useWallet();
  const attendance = useAttendance();
  const log = useQuery({
    queryKey: ['petNews', 'log'],
    queryFn: async (): Promise<PetNewsLog> => {
      try {
        const raw = await storage.getItem(petNewsKey);
        return raw ? (JSON.parse(raw) as PetNewsLog) : emptyPetNewsLog;
      } catch {
        return emptyPetNewsLog;
      }
    },
    staleTime: Infinity,
  });

  const now = clock();
  const p = pet.data;
  const line =
    p && log.data
      ? pickPetNews(
          petNewsCandidates({
            now,
            species: p.species as PetSpecies,
            totalFed: p.totalFed,
            fedToday: wallet.data?.fedToday ?? 0,
            adoptedAt: p.adoptedAt,
            lastFedAt: p.lastFedAt,
            mealsToday: mealsFedToday(wallet.data?.feedTimesToday ?? [], now),
            streak: attendance.state.streak,
            tasksDone: today.done,
            boxOpened: today.todayBoxOpened,
          }),
          log.data,
          now,
        )
      : null;

  useEffect(() => {
    if (!line || !log.data) return;
    const next = recordPetNews(log.data, line, clock());
    if (next === log.data) return;
    qc.setQueryData(['petNews', 'log'], next);
    void storage.setItem(petNewsKey, JSON.stringify(next));
  }, [line, log.data, clock, qc, storage]);

  return line;
}
