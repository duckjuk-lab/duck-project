/**
 * 고객센터·공지·탈퇴. Flutter: support/, settings/ (notices, withdraw)
 */

/** 자주 묻는 질문 주제. 교환·본인인증·충전소는 그 기능이 켜진 채널에서만 보여 준다 */
export type FaqTopic = '포인트' | '교환' | '본인인증' | '충전소' | '펫' | '계정';

export interface Faq {
  topic: FaqTopic;
  question: string;
  answer: string;
}

export const faqs: readonly Faq[] = [
  { topic: '포인트', question: '포인트가 안 들어왔어요', answer: '광고 보너스·퀴즈·출석 포인트는 바로 들어와요. 포인트 내역에 없으면 앱을 다시 켜 보고, 그래도 없으면 1:1 문의로 알려 주세요.' },
  { topic: '포인트', question: '포인트는 언제 사라지나요?', answer: '포인트는 모은 날부터 1년 동안 쓸 수 있어요. 사라지기 전에 포인트 내역 맨 위에서 알려 드려요.' },
  { topic: '교환', question: '기프티콘은 언제 오나요?', answer: '교환하면 3영업일 안에 기프티콘함으로 보내 드려요. 오면 알림으로 알려 드려요.' },
  { topic: '교환', question: '"확인이 더 필요해요"가 떠요', answer: '안전한 교환을 위해 확인하는 중이에요. 쓴 포인트는 돌려드렸고, 1:1 문의를 남겨 주시면 빠르게 확인해 드릴게요.' },
  { topic: '교환', question: '광고를 더 봐야 교환할 수 있대요', answer: '포인트를 공정하게 나누려고, 받은 보상만큼 광고를 봐 주신 분께 먼저 보내 드려요. 광고를 몇 번 더 보면 바로 교환할 수 있어요.' },
  { topic: '교환', question: '기프티콘이 만료됐어요', answer: '기간이 지난 기프티콘은 기프티콘함 "만료" 탭에 모여요. 만료 7일·1일 전에 알림으로 알려 드려요.' },
  { topic: '본인인증', question: '본인인증은 왜 하나요?', answer: '한 사람이 여러 계정으로 포인트를 받는 걸 막으려고 첫 교환 때 한 번만 해요.' },
  { topic: '충전소', question: '충전소 미션을 했는데 포인트가 안 와요', answer: '광고주 확인에 시간이 걸릴 수 있어요. 미션마다 적힌 확인 기간이 지나도 안 오면 미션 상세에서 "포인트가 안 들어왔어요"를 눌러 주세요.' },
  { topic: '펫', question: '펫이 다 자라면 무엇을 받나요?', answer: '펫이 다 자라면 기프티콘을 3영업일 안에 기프티콘함으로 보내 드려요. 그리고 새 펫을 키울 수 있어요.' },
  { topic: '계정', question: '탈퇴하면 포인트는 어떻게 되나요?', answer: '탈퇴하면 남은 포인트와 기프티콘은 모두 사라지고 되돌릴 수 없어요. 탈퇴 전에 교환해 주세요.' },
];

/** 켜진 기능에 맞는 질문만 */
export function visibleFaqs(on: { redemption: boolean; offerwall: boolean }): Faq[] {
  return faqs.filter((f) => ((f.topic !== '교환' && f.topic !== '본인인증') || on.redemption) && (f.topic !== '충전소' || on.offerwall));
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
