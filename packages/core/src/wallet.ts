/**
 * 포인트·먹이. Flutter: features/rewards/application/wallet.dart
 * 잔액과 내역은 늘 서버 기록을 쓴다. (Flutter 처럼 기기에 적립을 쌓아 두지 않는다)
 */

/** 포인트 내역 항목 이름. 화면마다 다르게 부르지 않도록 여기 것만 쓴다 (기획서 3-7) */
export const pointTitles = {
  attendance: '출석',
  attendanceBox: '출석 상자',
  quiz: '퀴즈',
  adBonus: '광고 보너스',
  missionBox: '미션 상자',
  roulette: '룰렛',
  station: '충전소',
  exchange: '교환',
} as const;

/** 서버가 하루 한도 안에서 주는 먹이 종류 (claim_food 의 kind) */
export type FoodKind = 'quiz' | 'today_box' | 'steps' | 'ad' | 'mission_box';

export interface PointEntry {
  at: Date;
  title: string;
  detail?: string;
  /** 적립은 양수, 사용은 음수 */
  points: number;
}

/** now 가 속한 달의 적립 합계와 사용 합계 (사용은 양수로) */
export function monthTotals(entries: Iterable<PointEntry>, now: Date): { earned: number; spent: number } {
  let earned = 0;
  let spent = 0;
  for (const e of entries) {
    if (e.at.getFullYear() !== now.getFullYear() || e.at.getMonth() !== now.getMonth()) continue;
    if (e.points > 0) earned += e.points;
    else spent -= e.points;
  }
  return { earned, spent };
}

/** 포인트는 모은 날부터 1년 동안 쓸 수 있다 (기획서 2-2) */
export const pointValidDays = 365;
/** 사라지기 며칠 전부터 알려 주는지 (기획서 2-3: 소멸 30일·7일 전) */
export const expiryNoticeDays = 30;

const dayMs = 24 * 60 * 60 * 1000;

/**
 * 곧 사라질 포인트 (포인트 내역 맨 위, 기획서 3-7).
 * 먼저 모은 포인트부터 쓴다고 보면(선입선출) 남은 잔액은 가장 최근에 모은 포인트들이다.
 * 그래서 최근 내역부터 거슬러 잔액만큼만 세면 되고, 오래된 내역이 잘려 있어도(최근 N건) 틀리지 않는다.
 * 잔액을 다 채우기 전에 내역이 끝나면 그보다 오래된 몫은 날짜를 몰라 세지 않는다 (덜 알려 줄 뿐 잘못 알리지 않는다).
 * 서버에 소멸 처리가 생기면 서버 값으로 바꾼다.
 */
export function expiringPoints(input: { balance: number; history: readonly PointEntry[]; now: Date; windowDays?: number }): { points: number; on: Date } | null {
  const windowEnd = input.now.getTime() + (input.windowDays ?? expiryNoticeDays) * dayMs;
  let remaining = Math.max(0, input.balance);
  let points = 0;
  let earliest: number | null = null;
  const earned = input.history.filter((e) => e.points > 0).sort((a, b) => b.at.getTime() - a.at.getTime());
  for (const e of earned) {
    if (remaining <= 0) break;
    const take = Math.min(remaining, e.points);
    remaining -= take;
    const expires = e.at.getTime() + pointValidDays * dayMs;
    if (expires > input.now.getTime() && expires <= windowEnd) {
      points += take;
      earliest = earliest === null ? expires : Math.min(earliest, expires);
    }
  }
  return points > 0 && earliest !== null ? { points, on: new Date(earliest) } : null;
}
