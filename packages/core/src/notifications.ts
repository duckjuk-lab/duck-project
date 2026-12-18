/**
 * 알림 종류와 설정 (기획서 2-4, 확정안 3-12). Flutter: features/settings/application/notification_prefs.dart
 */

/** 알림은 종류와 상관없이 하루 최대 3번 */
export const dailyPushLimit = 3;

export type PushKind =
  | 'giftArrived'
  | 'giftExpiry'
  | 'pointExpiry'
  | 'goalReady'
  | 'streak'
  | 'attendance'
  | 'petHungry'
  | 'adReady'
  | 'benefit'
  | 'mealBreakfast'
  | 'mealLunch'
  | 'mealDinner';

export interface PushKindInfo {
  id: PushKind;
  title: string;
  description: string;
  /** 밥 시간 알림 (설정에서 따로 묶는다) */
  meal?: boolean;
  /** 끌 수 없는 알림 (받은 기프티콘·포인트를 잃지 않게) */
  locked?: boolean;
}

export const pushKinds: readonly PushKindInfo[] = [
  { id: 'giftArrived', title: '기프티콘 도착', description: '교환한 기프티콘이 오면 알려드려요', locked: true },
  { id: 'giftExpiry', title: '기프티콘 만료', description: '쓰지 않은 기프티콘이 끝나기 7일·1일 전', locked: true },
  { id: 'pointExpiry', title: '포인트 소멸', description: '포인트가 사라지기 30일·7일 전', locked: true },
  { id: 'goalReady', title: '목표 상품 교환 가능', description: '목표 상품을 바꿀 수 있게 되면 한 번' },
  { id: 'streak', title: '연속 출석 지키기', description: '어제 쉬어서 연속이 끊길 것 같을 때' },
  { id: 'attendance', title: '출석 잊지 않게', description: '저녁 8시까지 출석하지 않았으면 알려드려요' },
  { id: 'petHungry', title: '펫이 배고플 때', description: '배고파요가 되면 한 번 알려드려요' },
  { id: 'adReady', title: '광고를 다시 볼 수 있을 때', description: "'되면 알려주세요'를 누른 경우에만 보내요" },
  { id: 'benefit', title: '혜택 소식', description: '새 미션, 제휴 상품 소식 (광고성 정보)' },
  { id: 'mealBreakfast', title: '아침밥', description: '아침 8시, 아직 안 먹었으면 알려드려요', meal: true },
  { id: 'mealLunch', title: '점심밥', description: '점심 11시, 아직 안 먹었으면 알려드려요', meal: true },
  { id: 'mealDinner', title: '저녁밥', description: '저녁 6시, 아직 안 먹었으면 알려드려요', meal: true },
];

const lockedKinds = pushKinds.filter((k) => k.locked).map((k) => k.id);

/** 저장한 적 없을 때 켜 두는 알림. 혜택 소식은 광고성 수신에 동의했을 때만. 밥 시간은 아침·저녁만 */
export function defaultPushPrefs(agreedBenefit: boolean): Set<PushKind> {
  return new Set<PushKind>([
    ...lockedKinds,
    'goalReady',
    'streak',
    'petHungry',
    'adReady',
    'attendance',
    ...(agreedBenefit ? (['benefit'] as const) : []),
    'mealBreakfast',
    'mealDinner',
  ]);
}

/** 저장된 설정을 읽을 때 끌 수 없는 알림은 늘 켠다 */
export function withLockedPush(saved: Iterable<PushKind>): Set<PushKind> {
  return new Set<PushKind>([...saved, ...lockedKinds]);
}

/** 켜고 끄기. 끌 수 없는 알림은 그대로 */
export function togglePush(prefs: ReadonlySet<PushKind>, kind: PushKind): Set<PushKind> {
  const next = new Set(prefs);
  if (lockedKinds.includes(kind)) return next;
  if (next.has(kind)) next.delete(kind);
  else next.add(kind);
  return next;
}

/** 알림 설정 줄 오른쪽 요약 */
export function notificationSummary(on: number): string {
  return on === 0 ? '모두 꺼짐' : `${on}개 켜짐`;
}
