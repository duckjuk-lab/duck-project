/**
 * 애정도: 먹이 성장과 별개인 두 번째 성장. Flutter: features/pet/application/affection.dart
 * 놀아주기로만 오르고(하루 5번, 서버가 센다) 먹이·포인트는 주지 않는다.
 */
import { isSameDay } from './day';

export const affectionDailyPlays = 5;

export const affectionLevels: readonly { title: string; from: number }[] = [
  { title: '낯가림', from: 0 },
  { title: '친구', from: 10 },
  { title: '단짝', from: 30 },
  { title: '가족', from: 60 },
  { title: '영원한 짝꿍', from: 100 },
];

export interface AffectionRecord {
  points: number;
  playsToday: number;
  playedOn: Date | null;
}

export const emptyAffection: AffectionRecord = { points: 0, playsToday: 0, playedOn: null };

export function affectionLevel(points: number) {
  let level = 1;
  affectionLevels.forEach((lv, i) => {
    if (points >= lv.from) level = i + 1;
  });
  const maxLevel = level === affectionLevels.length;
  const from = affectionLevels[level - 1]!.from;
  const to = maxLevel ? from : affectionLevels[level]!.from;
  return {
    level,
    title: affectionLevels[level - 1]!.title,
    maxLevel,
    /** 다음 레벨까지 0~1 (최고 레벨이면 1) */
    progress: maxLevel ? 1 : (points - from) / (to - from),
    toNext: maxLevel ? 0 : to - points,
  };
}

export function affectionPlaysLeft(r: AffectionRecord, now: Date): number {
  const today = r.playedOn && isSameDay(r.playedOn, now) ? r.playsToday : 0;
  return Math.max(0, affectionDailyPlays - today);
}
