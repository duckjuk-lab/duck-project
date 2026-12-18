/**
 * 오늘의 퀴즈. Flutter: features/quiz/application/quiz.dart
 * 문제·채점·지급(정답 1P + 먹이 5개)·하루 2번 제한은 서버가 한다 (20261225000001_daily_quiz.sql).
 * 서버에는 오늘 푼 상태를 읽는 호출이 없어, 화면 상태는 기기에 하루 단위로 둔다.
 * 기기 기록이 사라져도 서버가 already_answered 로 막아 다시 받을 수는 없다.
 */
export type QuizKind = 'daily' | 'brand';

export interface QuizQuestion {
  id: string;
  category: string;
  question: string;
  options: string[];
  /** 건강 정보 퀴즈의 출처 */
  source: string | null;
  health: boolean;
}

/** 서버 채점 결과. 맞히거나 기회를 다 쓰면 정답과 풀이가 함께 온다 */
export interface QuizVerdict {
  correct: boolean;
  attempts: number;
  answerIndex: number | null;
  explanation: string | null;
}

export interface QuizDayState {
  /** 이번에 고른 보기 */
  selected: number | null;
  /** 광고 보고 다시 풀기를 썼는지 */
  retried: boolean;
  /** 맞혀서 보상을 받았는지 */
  rewarded: boolean;
  /** 정답 보기를 눌렀는지 */
  revealed: boolean;
  answerIndex: number | null;
  explanation: string | null;
  /** 서버가 이미 오늘 끝났다고 했는데 기기 기록이 없을 때 */
  doneElsewhere: boolean;
  /** "이 퀴즈 유익했어요"를 눌렀는지 (문제 품질 데이터, 한 번만) */
  helpful: boolean;
  /** 맞힌 뒤 광고 보너스를 받았는지 (하루 한 번 권한다) */
  bonusTaken: boolean;
}

export const emptyQuizDay: QuizDayState = {
  selected: null,
  retried: false,
  rewarded: false,
  revealed: false,
  answerIndex: null,
  explanation: null,
  doneElsewhere: false,
  helpful: false,
  bonusTaken: false,
};

export function quizAnswered(s: QuizDayState): boolean {
  return s.selected !== null;
}

/** 정답을 보여 줄 때: 맞혔거나, 다시 풀기까지 틀렸거나, 정답 보기를 눌렀을 때 */
export function quizShowsAnswer(s: QuizDayState): boolean {
  return s.answerIndex !== null && quizAnswered(s) && (s.rewarded || s.retried || s.revealed);
}

/** 오늘 퀴즈를 다 했는지 (홈 미션 줄) */
export function quizDone(s: QuizDayState): boolean {
  return s.doneElsewhere || s.rewarded || quizShowsAnswer(s);
}

/** 한 번 틀린 뒤 다시 풀 수 있는지 (광고 1번) */
export function canRetryQuiz(s: QuizDayState): boolean {
  return quizAnswered(s) && !s.rewarded && !s.retried && !s.revealed;
}

export function applyVerdict(s: QuizDayState, choice: number, v: QuizVerdict): QuizDayState {
  return { ...s, selected: choice, rewarded: v.correct, answerIndex: v.answerIndex ?? s.answerIndex, explanation: v.explanation ?? s.explanation };
}

/** 맞힌 뒤 광고 보너스를 권할지: 맞혔고 아직 안 받았을 때만 (광고 자리가 켜져 있는지는 화면이 본다) */
export function offersQuizBonus(s: QuizDayState): boolean {
  return s.rewarded && !s.bonusTaken && !s.doneElsewhere;
}

/** 유익했어요는 정답·풀이를 본 뒤 한 번만 누른다 */
export function canMarkHelpful(s: QuizDayState): boolean {
  return quizShowsAnswer(s) && !s.helpful;
}

export function retryQuiz(s: QuizDayState): QuizDayState {
  return canRetryQuiz(s) ? { ...emptyQuizDay, retried: true } : s;
}

export function revealQuiz(s: QuizDayState, answer: { answerIndex: number; explanation: string }): QuizDayState {
  return { ...s, revealed: true, answerIndex: answer.answerIndex, explanation: answer.explanation };
}

/** 기기에 두는 키. 날이 바뀌면 다른 키라 어제 상태는 읽히지 않는다 */
export function quizStorageKey(kind: QuizKind, now: Date): string {
  const d = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
  return `quiz.${kind}.${d}`;
}

export function encodeQuizDay(s: QuizDayState): string {
  return JSON.stringify(s);
}

export function decodeQuizDay(raw: string | null): QuizDayState {
  if (!raw) return emptyQuizDay;
  try {
    const v = JSON.parse(raw) as Partial<QuizDayState>;
    return { ...emptyQuizDay, ...v };
  } catch {
    return emptyQuizDay;
  }
}
