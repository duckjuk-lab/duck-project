import { useEffect } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { queryKeys, rejectReason } from '@dukbune/api';
import {
  emptyPetNewsLog,
  mealsFedToday,
  petNewsCandidates,
  pickPetNews,
  quizDone,
  recordPetNews,
  type PetNewsLog,
  type PetSpecies,
} from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { useApi, useClock } from './api';
import { useQuiz } from './quiz';
import { snackAdPlacement, useAdAvailable, useAdUsed, useAttendance, usePet, useWallet } from './server';

/** 오늘 할 일 4번째 칸: 광고 이만큼 보기 */
export const todayAdGoal = 3;

export interface TodayTask {
  id: 'attend' | 'meal' | 'quiz' | 'ads';
  title: string;
  done: boolean;
  current?: number;
  goal?: number;
}

/**
 * 오늘 할 일 4칸과 오늘 상자. Flutter: features/today
 * 다 하면 오늘 상자를 연다: claim_food('today_box') 먹이 5개 (하루 한 번은 서버가 지킨다).
 */
export function useToday() {
  const clock = useClock();
  const api = useApi();
  const qc = useQueryClient();
  const attendance = useAttendance();
  const wallet = useWallet();
  const quiz = useQuiz('daily');
  const adsWatched = useAdUsed(snackAdPlacement);
  const adsAvailable = useAdAvailable(snackAdPlacement);

  const allTasks: TodayTask[] = [
    { id: 'attend', title: '출석하기', done: attendance.state.attendedToday },
    { id: 'meal', title: '밥 시간에 먹이 주기', done: mealsFedToday(wallet.data?.feedTimesToday ?? [], clock()).size > 0 },
    { id: 'quiz', title: '오늘의 퀴즈 풀기', done: quizDone(quiz.state) },
    { id: 'ads', title: `광고 ${todayAdGoal}번 보기`, done: adsWatched >= todayAdGoal, current: Math.min(adsWatched, todayAdGoal), goal: todayAdGoal },
  ];
  // 광고를 낼 수 없으면 할 수 없는 칸이라 빼고 센다 (안 그러면 오늘 상자를 열 수 없다)
  const tasks = adsAvailable ? allTasks : allTasks.filter((t) => t.id !== 'ads' || t.done);
  const done = tasks.filter((t) => t.done).length;
  const todayBoxOpened = wallet.data?.todayBoxOpened ?? false;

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

  return { tasks, done, todayBoxOpened, canOpenTodayBox: done === tasks.length && !todayBoxOpened, openTodayBox };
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
