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

/**
 * 오늘 할 일 4칸 (기획서 3-5).
 * 상자는 광고로 여니, 광고를 낼 수 없으면(앱인토스 500명 전: 1005) 상자 칸을 빼고 3칸으로 센다.
 */
export function todayTasks(p: TodayProgress, openedBoxCount: number, boxesAvailable = true): TodayTask[] {
  const base: TodayTask[] = [
    { id: 'attend', title: '출석하기', done: p.attendedToday },
    { id: 'meal', title: '밥 시간에 먹이 주기', done: p.mealsToday.size > 0 },
    { id: 'quiz', title: '오늘의 퀴즈 풀기', done: p.quizDone },
  ];
  if (!boxesAvailable) return base;
  return [
    ...base,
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

/** 오늘 연 미션 상자는 기기에 하루 단위로 둔다 (몇 개 열었는지는 서버 ad_rewards 가 센다) */
export function missionBoxStorageKey(now: Date): string {
  return `missionBoxes:${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
}

const boxSources: readonly BoxSource[] = ['attendance', 'breakfast', 'lunch', 'dinner', 'quiz'];

export function decodeOpenedBoxes(raw: string | null): Set<BoxSource> {
  try {
    const list: unknown = raw ? JSON.parse(raw) : [];
    return new Set(Array.isArray(list) ? list.filter((x): x is BoxSource => boxSources.includes(x as BoxSource)) : []);
  } catch {
    return new Set();
  }
}

/**
 * 연 상자: 기기 기록에 서버가 센 수를 맞춘다. 다른 기기에서 열었거나 기록이 지워졌으면
 * 받은 상자 순서대로 서버 수만큼 연 것으로 본다.
 */
export function openedBoxes(earned: readonly BoxSource[], stored: ReadonlySet<BoxSource>, serverCount: number): Set<BoxSource> {
  const opened = new Set([...stored].filter((b) => earned.includes(b)));
  for (const b of earned) {
    if (opened.size >= serverCount) break;
    opened.add(b);
  }
  return opened;
}

/** 오늘 "상자가 도착했어요" 를 보여 준 상자 (기기에 하루 단위) */
export function boxArrivalStorageKey(now: Date): string {
  return missionBoxStorageKey(now).replace('missionBoxes:', 'boxArrivals:');
}

/** 새로 도착했다고 알릴 상자: 안 연 상자 중 아직 알리지 않은 마지막 것 (방금 한 미션) */
export function boxToAnnounce(unopened: readonly BoxSource[], announced: ReadonlySet<BoxSource>): BoxSource | null {
  const fresh = unopened.filter((b) => !announced.has(b));
  return fresh[fresh.length - 1] ?? null;
}
