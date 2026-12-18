/**
 * 업적 배지 (기획서 3-10, 3-14). Flutter: features/my/application/badges.dart
 * 보상 없이 모으는 재미만 준다. 한 번 받은 배지는 기록이 바뀌어도 남는다.
 */

export type AchievementBadge = 'firstAttend' | 'week' | 'month' | 'growing' | 'grown' | 'bestFriend' | 'quizMaster' | 'firstGift';

export const badgeInfo: Record<AchievementBadge, { title: string; condition: string }> = {
  firstAttend: { title: '첫 출석', condition: '처음 출석했어요' },
  week: { title: '일주일 개근', condition: '7일 연속 출석' },
  month: { title: '한 달 개근', condition: '30일 연속 출석' },
  growing: { title: '쑥쑥 자라는 중', condition: '펫이 3단계가 됐어요' },
  grown: { title: '다 키웠어요', condition: '펫을 끝까지 키웠어요' },
  bestFriend: { title: '단짝', condition: '애정도 단짝이 됐어요' },
  quizMaster: { title: '강아지 상식 박사', condition: '강아지 상식 10문제를 다 풀었어요' },
  firstGift: { title: '첫 기프티콘', condition: '처음으로 기프티콘을 받았어요' },
};

export interface BadgeRecord {
  streak: number;
  attendedToday: boolean;
  petStage: number;
  petGrown: boolean;
  affectionLevel: number;
  quizSeriesDone: boolean;
  hasCoupon: boolean;
}

/** 지금 기록으로 받을 수 있는 배지 */
export function badgesMet(r: BadgeRecord): Set<AchievementBadge> {
  const met = new Set<AchievementBadge>();
  if (r.streak >= 1 || r.attendedToday) met.add('firstAttend');
  if (r.streak >= 7) met.add('week');
  if (r.streak >= 30) met.add('month');
  if (r.petStage >= 3) met.add('growing');
  if (r.petGrown) met.add('grown');
  if (r.affectionLevel >= 3) met.add('bestFriend');
  if (r.quizSeriesDone) met.add('quizMaster');
  if (r.hasCoupon) met.add('firstGift');
  return met;
}
