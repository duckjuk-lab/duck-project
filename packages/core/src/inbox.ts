/**
 * 알림함 (기획서 3-11). Flutter: features/inbox/application/inbox.dart
 */

export type InboxKind = 'pet' | 'reward' | 'exchange' | 'notice';

/** 탭 순서와 이름 */
export const inboxTabs: readonly { id: InboxKind | 'all'; label: string }[] = [
  { id: 'all', label: '전체' },
  { id: 'pet', label: '펫' },
  { id: 'reward', label: '보상' },
  { id: 'exchange', label: '교환' },
  { id: 'notice', label: '공지' },
];

/** 보관 기간 (확정안 3-12) */
export const inboxKeepDays = 90;

export interface InboxItem {
  kind: InboxKind;
  title: string;
  body: string;
  at: Date;
  /** 누르면 갈 화면 */
  route?: string;
}

/** 보관 기간 안의 알림만, 최근 것부터 */
export function keptInbox<T extends InboxItem>(items: Iterable<T>, now: Date): T[] {
  const keepMs = inboxKeepDays * 86_400_000;
  return [...items].filter((i) => now.getTime() - i.at.getTime() < keepMs).sort((a, b) => b.at.getTime() - a.at.getTime());
}
