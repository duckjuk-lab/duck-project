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
