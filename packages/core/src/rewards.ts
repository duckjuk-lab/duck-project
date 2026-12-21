/**
 * 운영 기획의 보상 값 (docs/operations-plan.md). 1P = 1원.
 * Flutter: app/lib/features/rewards/application/reward_rules.dart
 *
 * 실제 지급은 서버가 정한다. 앱은 안내 문구와 화면 계산에만 쓴다.
 */

/** 출석: 매일 1P + 먹이 5개, 7일째 상자 5P (광고 보면 2배) */
export const attendancePoints = 1;
export const attendanceFood = 5;
export const attendanceCycle = 7;
export const attendanceGiftPoints = 5;

/** 퀴즈: 정답 1P + 먹이 5개 */
export const quizPoints = 1;
export const quizFood = 5;

/** 오늘의 미션: 보상형 광고 1회 = 미션 1회, 하루 10회. 1회마다 1~10P 랜덤(기대값 2P) + 먹이 10개 */
export const adDailyLimit = 10;
export const adFood = 10;

/** 버튼에 적는 광고 길이 (확정안 2-1: 보상과 길이를 먼저 보여 준다). 광고사가 정해지면 맞춘다 */
export const adLengthSeconds = 15;
/** 광고 버튼 문구: `광고 보고 보너스 받기 · 15초` */
export const adLabel = (reward: string): string => `광고 보고 ${reward} · ${adLengthSeconds}초`;
/** 보상을 바로 위에 적은 곳에서 짧게 */
export const adShortLabel = `광고 보기 · ${adLengthSeconds}초`;

/** 광고 보너스 확률표 (기대값 2P). 실제 확률·지급은 서버가 정한다. */
export const adBonusOdds = [
  { label: '1P', points: 1, percent: 70 },
  { label: '2P', points: 2, percent: 15 },
  { label: '5P', points: 5, percent: 10 },
  { label: '10P', points: 10, percent: 5 },
] as const;

/** 광고 보너스 1번의 기대값 (확률표 기준, 반올림) */
export const adBonusExpected = Math.round(adBonusOdds.reduce((s, o) => s + o.points * o.percent, 0) / 100);

/**
 * 오늘 더 받을 수 있는 포인트 (혜택 탭 맨 위 요약, 확정안 3-3).
 * 출석·퀴즈·광고 보너스 남은 횟수만 센다. 광고 보너스는 랜덤이라 화면에서 "약"을 붙인다.
 */
export function pointsLeftToday(p: { attendedToday: boolean; quizzesLeft: number; adsLeft: number }): number {
  return (p.attendedToday ? 0 : attendancePoints) + p.quizzesLeft * quizPoints + Math.max(0, p.adsLeft) * adBonusExpected;
}

/** 룰렛: 무료 1회(기대값 2P), 가끔 50P. 추가 회전은 광고. */
export const rouletteJackpot = 50;

/** 펫 키우기: 먹이 2,000개를 주면 1,500원 기프티콘 */
export const petGrowFood = 2000;
export const petGiftWon = 1500;

/** 성장 단계 수 (단계마다 먹이 400개) */
export const petStages = 5;

/** 하루에 모을 수 있는 먹이 (광고 10회 + 퀴즈 + 출석) */
export const expectedDailyFood = adDailyLimit * adFood + quizFood + attendanceFood;

/** 스트릭 지키기: 연속 3일 이상이 어제 끊겼을 때, 7일에 한 번, 광고 1번 */
export const streakProtectMinDays = 3;
export const streakProtectEveryDays = 7;
