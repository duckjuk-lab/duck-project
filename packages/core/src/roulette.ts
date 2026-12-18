/**
 * 룰렛 (기획서 2-2, 3-11). Flutter: features/rewards/application/roulette.dart
 * 결과는 서버가 정한다. 앱은 칸 그림과 확률표 표시에만 쓴다.
 */
import { rouletteJackpot } from './rewards';

/** 룰렛 칸 (그림에 보이는 칸) */
export const rouletteSlots = [1, 2, 1, 3, 1, 5, 2, rouletteJackpot] as const;

export interface RouletteOdd {
  points: number;
  percent: number;
}

/** 기본 확률 (기대값 약 2P, 가끔 50P). 서버 표가 없을 때만 쓴다 */
export const defaultRouletteOdds: readonly RouletteOdd[] = [
  { points: 1, percent: 63 },
  { points: 2, percent: 25 },
  { points: 3, percent: 8 },
  { points: 5, percent: 3 },
  { points: rouletteJackpot, percent: 1 },
];

/** 광고 보고 더 돌릴 수 있는 횟수 (임시) */
export const rouletteAdSpinLimit = 1;

export interface RouletteOddsState {
  odds: readonly RouletteOdd[];
  /** 운영자가 예약한 변경. 적용 3일 전부터 확률표에 알린다 */
  upcoming: { from: Date; odds: readonly RouletteOdd[] } | null;
}

/** 서버 roulette_odds_schedule 행 → 지금 확률 + 예약된 변경 */
export function rouletteOddsFromRows(rows: readonly { effective_from: string; odds: readonly RouletteOdd[] }[], now: Date): RouletteOddsState {
  const sorted = rows
    .map((r) => ({ from: new Date(r.effective_from), odds: r.odds }))
    .sort((a, b) => a.from.getTime() - b.from.getTime());
  const applied = sorted.filter((r) => r.from <= now);
  const next = sorted.find((r) => r.from > now);
  return {
    odds: applied.at(-1)?.odds ?? defaultRouletteOdds,
    upcoming: next ?? null,
  };
}

/** 확률표에서 하나를 뽑는다 (가짜 서버·테스트용). roll 은 0~99 */
export function pickByOdds(odds: readonly RouletteOdd[], roll: number): number {
  let left = roll;
  for (const o of odds) {
    if (left < o.percent) return o.points;
    left -= o.percent;
  }
  return odds[0]?.points ?? 0;
}
