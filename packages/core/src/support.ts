/**
 * 고객센터·공지·탈퇴. Flutter: support/, settings/ (notices, withdraw)
 */
import { adDailyLimit, petGiftWon, petGrowFood, streakProtectMinDays } from './rewards';
import { formatNumber } from './korean';

/** 자주 묻는 질문 주제. 교환·충전소는 그 기능이 켜진 채널에서만 보여 준다 */
export type FaqTopic = '교환' | '포인트' | '충전소' | '광고' | '펫' | '출석' | '계정';

export interface Faq {
  topic: FaqTopic;
  question: string;
  answer: string;
}

export const faqs: readonly Faq[] = [
  { topic: '교환', question: '기프티콘은 언제 와요?', answer: '교환하고 3영업일 안에 기프티콘함으로 보내 드려요. 도착하면 알림으로 알려 드려요.' },
  { topic: '교환', question: '"오늘 교환 신청이 많아요"가 떠요', answer: '신청은 정상으로 받았어요. 다음 날부터 순서대로 보내 드리고, 3영업일 안에 도착해요.' },
  { topic: '교환', question: '기프티콘 유효기간이 지났어요', answer: '기프티콘마다 사용 기한이 있어요. 만료 7일·1일 전에 알림을 드려요. 지난 기프티콘은 다시 드릴 수 없어요.' },
  { topic: '포인트', question: '포인트는 언제 사라져요?', answer: '받은 날부터 1년이에요. 사라지기 30일·7일 전에 알려 드려요.' },
  { topic: '포인트', question: '1P는 얼마예요?', answer: '1P는 1원이에요.' },
  { topic: '충전소', question: '충전소 미션을 했는데 포인트가 안 들어와요', answer: '충전소 미션은 광고주 확인 뒤 들어와서 시간이 걸릴 수 있어요. 충전소의 "확인 중"에서 상태를 볼 수 있어요.' },
  { topic: '광고', question: '광고가 안 떠요', answer: `잠시 뒤에 다시 해 주세요. 광고는 하루 ${adDailyLimit}번까지 볼 수 있고, 볼 수 있는 광고가 잠깐 없을 때도 있어요.` },
  { topic: '광고', question: '광고를 끝까지 봤는데 보상이 없어요', answer: '불편을 드려 죄송해요. 1:1 문의에 본 시간을 남겨 주시면 확인해서 넣어 드려요.' },
  { topic: '펫', question: '펫이 아프거나 없어질 수 있나요?', answer: '아니에요. 오래 안 오셔도 "기다렸어요" 하고 기다리고 있을 뿐이에요.' },
  { topic: '펫', question: '펫을 다 키우면 어떻게 돼요?', answer: `먹이 ${formatNumber(petGrowFood)}개를 먹이면 ${formatNumber(petGiftWon)}원 기프티콘을 보내 드려요.` },
  { topic: '펫', question: '밥 시간을 놓치면요?', answer: '아무 일도 없어요. 다음 밥 시간에 맞춰 주시면 돼요.' },
  { topic: '출석', question: '연속 출석이 끊겼어요', answer: `${streakProtectMinDays}일 이상 연속이었다면 다음 날 광고 1번으로 이어 갈 수 있어요. 7일에 한 번이에요.` },
  { topic: '계정', question: '탈퇴하면 포인트는요?', answer: '탈퇴하면 포인트와 기프티콘이 모두 사라져요. 탈퇴 전에 교환하거나 사용해 주세요.' },
];

/** 켜진 기능에 맞는 질문만 */
export function visibleFaqs(on: { redemption: boolean; offerwall: boolean }): Faq[] {
  return faqs.filter((f) => (f.topic !== '교환' || on.redemption) && (f.topic !== '충전소' || on.offerwall));
}

/** 1:1 문의 종류 (서버 support_inquiries.kind) */
export type InquiryKind = 'points' | 'exchange' | 'station' | 'account' | 'etc';

export const inquiryKinds: readonly { id: InquiryKind; label: string }[] = [
  { id: 'points', label: '포인트' },
  { id: 'exchange', label: '교환·기프티콘' },
  { id: 'station', label: '충전소' },
  { id: 'account', label: '계정' },
  { id: 'etc', label: '기타' },
];

/** 서버 check 와 같은 길이 (앞뒤 공백 뺀 글자 수) */
export const inquiryMinLength = 5;
export const inquiryMaxLength = 1000;
/** 한 사람이 하루에 남길 수 있는 문의 (서버 트리거가 센다) */
export const inquiryDailyLimit = 10;

export function inquiryReady(body: string): boolean {
  const n = body.trim().length;
  return n >= inquiryMinLength && n <= inquiryMaxLength;
}

/** 공지 종류 (서버 notices.kind) */
export type NoticeKind = 'info' | 'event' | 'update' | 'odds_change';

export const noticeKinds: readonly { id: NoticeKind; label: string }[] = [
  { id: 'info', label: '안내' },
  { id: 'event', label: '이벤트' },
  { id: 'update', label: '업데이트' },
  { id: 'odds_change', label: '확률 변경' },
];

export function noticeLabel(kind: string): string {
  return noticeKinds.find((k) => k.id === kind)?.label ?? '안내';
}

/** 탈퇴 이유 (서버 withdraw 의 p_reason) */
export type WithdrawReason = 'few_points' | 'hard_exchange' | 'too_many_ads' | 'boring_pet' | 'other_app' | 'etc';

export const withdrawReasons: readonly { id: WithdrawReason; label: string }[] = [
  { id: 'few_points', label: '포인트가 잘 안 모여요' },
  { id: 'hard_exchange', label: '교환이 어려워요' },
  { id: 'too_many_ads', label: '광고가 너무 많아요' },
  { id: 'boring_pet', label: '펫 키우기가 재미없어요' },
  { id: 'other_app', label: '다른 앱을 쓰려고요' },
  { id: 'etc', label: '기타' },
];
