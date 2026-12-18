import type { Api, MockLedgerRow } from '@dukbune/api';
import { routes, type AppRoute, type TabId } from '@dukbune/features';
import { emptyQuizDay, encodeQuizDay, quizStorageKey } from '@dukbune/core';
import type { Channel, Platform } from '@dukbune/platform';

/** 화면 모음의 칸 하나: 어떤 상태로 어느 화면을 여는지 */
export interface Scenario {
  id: string;
  title: string;
  /** 무엇을 보는 칸인지 한 줄 */
  note?: string;
  route: AppRoute;
  tab?: TabId;
  onboarded: boolean;
  channel: Channel;
  /** 광고를 낼 수 없는 상태 (토스 자연 유입 500명 전, 에러 1005) */
  adsBlocked?: boolean;
  /** 열기 전에 예시 데이터를 만든다 */
  setup?: (api: Api, platform: Platform) => Promise<unknown>;
  /** 처음부터 있는 원장 기록 (오래전 적립처럼 setup 으로 못 만드는 상태) */
  seedLedger?: readonly MockLedgerRow[];
}

const base = { onboarded: true, channel: 'toss' as const };
const attended = async (api: Api) => api.attendance.checkIn();
const daysAgo = (n: number) => new Date(Date.now() - n * 24 * 60 * 60 * 1000).toISOString();
/** 출석하고 먹이를 줘서(밥 시간이면) 상자가 온 상태 */
const boxesWaiting = async (api: Api) => {
  await api.attendance.checkIn();
  await api.pet.feed(1, 'preview-feed');
};
/** 출석·먹이·퀴즈를 하고 상자 2개를 연 상태 (상자 하나만 더 열면 오늘 상자) */
const threeOfFour = async (api: Api, platform: Platform) => {
  await boxesWaiting(api);
  await platform.storage.setItem(quizStorageKey('daily', new Date()), encodeQuizDay({ ...emptyQuizDay, doneElsewhere: true }));
  for (const id of ['box-1', 'box-2']) await api.ads.claim({ channel: 'toss', placement: 'mission_box', requestId: id });
};
/** 340일 전에 받은 미션 보상 320P (25일 뒤 사라진다) + 최근 적립 */
const oldPoints: readonly MockLedgerRow[] = [
  { currency: 'point', delta: 320, source: 'mission', created_at: daysAgo(340) },
  { currency: 'point', delta: 12, source: 'attendance', created_at: daysAgo(3) },
];

export const sections: readonly { title: string; items: readonly Scenario[] }[] = [
  {
    title: '처음 온 사람 (온보딩)',
    items: [
      { id: 'terms', title: '약관 동의', route: routes.root, onboarded: false, channel: 'toss' },
      { id: 'guardian', title: '반려동물 있어요?', route: routes.guardian, onboarded: false, channel: 'toss' },
      { id: 'pet-pick', title: '펫 고르기', route: routes.petPick, onboarded: false, channel: 'toss' },
      { id: 'first-feed', title: '첫 먹이', route: routes.firstFeed, onboarded: false, channel: 'toss' },
      { id: 'first-point', title: '첫 보상', route: routes.firstPoint, onboarded: false, channel: 'toss' },
      { id: 'notify-ask', title: '알림 묻기', route: routes.notifyAsk, onboarded: false, channel: 'toss' },
    ],
  },
  {
    title: '탭',
    items: [
      { ...base, id: 'home', title: '홈', route: routes.root, tab: 'home' },
      { ...base, id: 'benefit', title: '혜택', route: routes.root, tab: 'benefit' },
      { ...base, id: 'pet-tab', title: '펫', route: routes.root, tab: 'pet' },
      { ...base, id: 'my', title: 'MY', route: routes.root, tab: 'my' },
    ],
  },
  {
    title: '보상',
    items: [
      { ...base, id: 'quiz', title: '오늘의 퀴즈', route: routes.quiz },
      { ...base, id: 'attendance', title: '출석 보상', route: routes.attendance, setup: attended },
      { ...base, id: 'points', title: '포인트 내역', route: routes.points, setup: attended },
      { ...base, id: 'pet', title: '펫 방', route: routes.pet },
    ],
  },
  {
    title: 'MY·고객센터',
    items: [
      { ...base, id: 'inbox', title: '알림함', route: routes.inbox },
      { ...base, id: 'settings', title: '설정', route: routes.settings },
      { ...base, id: 'notices', title: '공지사항', route: routes.notices },
      { ...base, id: 'terms-list', title: '약관 및 정책', route: routes.terms },
      { ...base, id: 'licenses', title: '오픈소스 라이선스', route: routes.licenses },
      { ...base, id: 'withdraw', title: '탈퇴', route: routes.withdraw },
      { ...base, id: 'support', title: '고객센터', route: routes.support },
      { ...base, id: 'inquiry', title: '문의하기', route: routes.inquiry },
    ],
  },
  {
    title: '특별한 상태',
    items: [
      { ...base, id: 'ads-blocked', title: '홈 · 광고 없음', note: '토스 자연 유입 500명 전 (에러 1005)', route: routes.root, tab: 'home', adsBlocked: true },
      { ...base, id: 'home-attended', title: '홈 · 출석 뒤', route: routes.root, tab: 'home', setup: attended },
      { ...base, id: 'home-boxes', title: '홈 · 열지 않은 상자', note: '출석하고 먹이를 줘서 상자가 온 상태 (밥 시간이면 2개). 배지를 누르면 목록', route: routes.root, tab: 'home', setup: boxesWaiting },
      { ...base, id: 'home-today-3', title: '홈 · 오늘 할 일 3/4', note: '출석·퀴즈를 하고 상자 2개를 연 상태. 밥 시간에 열면 3/4 (상자 하나만 더 열면 오늘 상자)', route: routes.root, tab: 'home', setup: threeOfFour },
      { id: 'app-home', title: '홈 · 단독 앱', note: '토스가 아닌 안드로이드 앱 채널', route: routes.root, tab: 'home', onboarded: true, channel: 'app' },
      { id: 'app-settings', title: '설정 · 단독 앱', note: '자체 뒤로 버튼·알림 설정·로그아웃이 보인다', route: routes.settings, onboarded: true, channel: 'app' },
      { id: 'app-notifications', title: '알림 설정 · 단독 앱', note: '기기 알림을 쓰는 앱만. 끌 수 없는 알림은 항상 켜짐', route: routes.notificationSettings, onboarded: true, channel: 'app' },
      { id: 'app-support', title: '고객센터 · 단독 앱', note: '카카오톡 채널은 앱 밖 링크라 단독 앱만', route: routes.support, onboarded: true, channel: 'app' },
      { ...base, id: 'points-expiring', title: '포인트 내역 · 곧 사라짐', note: '1년이 다 되어 가는 포인트가 있을 때', route: routes.points, seedLedger: oldPoints },
    ],
  },
];

export const allScenarios = sections.flatMap((s) => s.items);
export const defaultScenario: Scenario = { ...base, id: 'app', title: '덕분에', route: routes.root };
