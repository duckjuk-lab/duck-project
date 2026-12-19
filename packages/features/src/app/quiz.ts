import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { queryKeys, rejectReason } from '@dukbune/api';
import {
  applyVerdict,
  decodeQuizDay,
  emptyQuizDay,
  encodeQuizDay,
  retryQuiz,
  revealQuiz,
  quizStorageKey,
  type QuizDayState,
  type QuizKind,
} from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { useApi, useClock } from './api';

/**
 * 오늘의 퀴즈. 문제·채점은 서버, 화면 상태(고른 보기·다시 풀기·정답 보기)는 기기에 하루 단위로 둔다.
 * Flutter 와 같은 방식이다 (DayStore). 서버에 오늘 상태를 읽는 호출이 생기면 그것으로 바꾼다.
 */
export function useQuiz(kind: QuizKind) {
  const api = useApi();
  const clock = useClock();
  const { storage, analytics } = usePlatform();
  const qc = useQueryClient();
  const key = quizStorageKey(kind, clock());
  const dayKey = ['quiz', 'day', key] as const;

  const question = useQuery({ queryKey: queryKeys.quiz(kind), queryFn: () => api.quiz.today(kind) });
  const day = useQuery({ queryKey: dayKey, queryFn: async () => decodeQuizDay(await storage.getItem(key).catch(() => null)), staleTime: Infinity });
  const state: QuizDayState = day.data ?? emptyQuizDay;

  const save = async (next: QuizDayState) => {
    qc.setQueryData(dayKey, next);
    // 기기에 못 적어도 채점은 서버에 남았다
    await storage.setItem(key, encodeQuizDay(next)).catch(() => undefined);
  };

  const answer = useMutation({
    mutationFn: async (choice: number) => {
      try {
        const verdict = await api.quiz.submit(kind, choice);
        await save(applyVerdict(state, choice, verdict));
        if (verdict.correct) void qc.invalidateQueries({ queryKey: queryKeys.wallet });
      } catch (e) {
        // 기기 기록이 없어졌어도 서버가 이미 끝났다고 하면 끝난 것으로 보여 준다
        if (rejectReason(e) === 'already_answered') await save({ ...state, doneElsewhere: true });
        else throw e;
      }
    },
  });

  const reveal = useMutation({
    mutationFn: async () => {
      const r = await api.quiz.reveal(kind);
      await save(revealQuiz(state, r));
    },
  });

  return {
    question,
    day,
    state,
    answer,
    reveal,
    retry: () => save(retryQuiz(state)),
    /** 유익했어요: 기기에 남기고 분석 이벤트로 보낸다 (서버 저장은 퀴즈 서버 연동 때) */
    markHelpful: () => {
      if (state.helpful) return Promise.resolve();
      analytics.track('quiz_helpful', { kind });
      return save({ ...state, helpful: true });
    },
    bonusTaken: () => save({ ...state, bonusTaken: true }),
  };
}
