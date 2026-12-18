/**
 * 미션 상자와 오늘 할 일 4칸. Flutter: features/rewards/application/mission_box.dart, features/today/application/today_tasks.dart
 */
import { meals, type Meal } from './meal';

/** 미션을 하면 받는 상자 (광고를 보면 열린다). 하루 최대 5개 */
export type BoxSource = 'attendance' | 'breakfast' | 'lunch' | 'dinner' | 'quiz';

export const boxLabels: Record<BoxSource, string> = {
  attendance: '출석',
  breakfast: '아침밥',
  lunch: '점심밥',
  dinner: '저녁밥',
  quiz: '퀴즈',
};

/** `출석 상자`, `아침밥 상자` */
export function boxName(source: BoxSource): string {
  return `${boxLabels[source]} 상자`;
}

/** 오늘 할 일 4번째 칸: 상자 이만큼 열기 */
export const todayBoxGoal = 3;
/** 오늘 상자에서 나오는 먹이 */
export const todayBoxFood = 5;
/** 오늘 상자에서 나오는 꾸미기 조각 */
export const todayBoxDecorPieces = 1;

export interface TodayProgress {
  attendedToday: boolean;
  mealsToday: ReadonlySet<Meal>;
  quizDone: boolean;
}

/** 오늘 받은 상자 (출석 → 밥 시간 → 퀴즈 순서) */
export function earnedBoxes(p: TodayProgress): BoxSource[] {
  return [
    ...(p.attendedToday ? (['attendance'] as const) : []),
    ...meals.filter((m) => p.mealsToday.has(m.id)).map((m) => m.id),
    ...(p.quizDone ? (['quiz'] as const) : []),
  ];
}

/** 아직 안 연 상자 */
export function unopenedBoxes(p: TodayProgress, opened: ReadonlySet<BoxSource>): BoxSource[] {
  return earnedBoxes(p).filter((b) => !opened.has(b));
}

export interface TodayTask {
  id: 'attend' | 'meal' | 'quiz' | 'boxes';
  title: string;
  done: boolean;
  /** 횟수를 세는 칸만 (상자 1/3) */
  current?: number;
  goal?: number;
}

/** 오늘 할 일 4칸 (기획서 3-5) */
export function todayTasks(p: TodayProgress, openedBoxCount: number): TodayTask[] {
  return [
    { id: 'attend', title: '출석하기', done: p.attendedToday },
    { id: 'meal', title: '밥 시간에 먹이 주기', done: p.mealsToday.size > 0 },
    { id: 'quiz', title: '오늘의 퀴즈 풀기', done: p.quizDone },
    {
      id: 'boxes',
      title: `미션 상자 ${todayBoxGoal}개 열기`,
      done: openedBoxCount >= todayBoxGoal,
      current: Math.min(openedBoxCount, todayBoxGoal),
      goal: todayBoxGoal,
    },
  ];
}

/** 4칸을 다 해야 오늘 상자를 열 수 있다 */
export function canOpenTodayBox(tasks: readonly TodayTask[], openedToday: boolean): boolean {
  return !openedToday && tasks.every((t) => t.done);
}
