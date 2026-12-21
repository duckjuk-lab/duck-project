import type { ColorName, EmojiName } from '@dukbune/ui';

/**
 * 포인트 충전소(오퍼월) 예시 데이터와 규칙. Flutter: benefit/application/offerwall.dart
 * 오퍼월사 계약 전이라 서버에 없다: 화면은 이 예시로 그리고, 연동 때 목록·상태를 서버 값으로 바꾼다.
 */

/** 오퍼월 광고 1건에서 우리 몫 (광고주 단가의 60%) */
const offerOurShare = 0.6;
/** 우리 몫 중 유저에게 주는 포인트 비율 (70%) */
const offerUserShare = 0.7;
/** 광고주 단가(원) → 유저가 받는 포인트 (1P = 1원) */
export const offerUserPoints = (won: number) => Math.round(won * offerOurShare * offerUserShare);

export const offerKinds = { install: '앱 설치', signUp: '회원가입', finance: '금융·보험', shopping: '쇼핑', engage: '참여형' } as const;
export type OfferKind = keyof typeof offerKinds;

export const offerSorts = { points: '포인트 높은 순', easy: '빨리 끝나는 순', latest: '새로 들어온 순' } as const;
export type OfferSort = keyof typeof offerSorts;

export const offerStatuses = { pending: '확인 중', granted: '받음', rejected: '지급 안 됨' } as const;
export type OfferStatus = keyof typeof offerStatuses;

export interface Offer {
  id: string;
  kind: OfferKind;
  emoji: EmojiName;
  tile: ColorName;
  hint: string;
  title: string;
  /** 말풍선처럼 좁은 곳에 쓰는 짧은 이름 */
  shortName: string;
  points: number;
  minutes: number;
  minutesLabel: string;
  steps: readonly string[];
  cautions: readonly string[];
  payout: string;
  isNew: boolean;
}

interface OfferInput extends Pick<Offer, 'id' | 'kind' | 'emoji' | 'tile' | 'hint' | 'title' | 'minutes' | 'steps'>, Partial<Pick<Offer, 'cautions' | 'payout' | 'isNew' | 'shortName'>> {
  /** 광고주가 내는 단가 (원) */
  advertiserWon: number;
}

const offer = ({ advertiserWon, ...o }: OfferInput): Offer => ({
  cautions: [],
  payout: '보통 10분 안에 들어와요',
  isNew: false,
  shortName: o.title,
  ...o,
  points: offerUserPoints(advertiserWon),
  minutesLabel: o.minutes < 60 ? `${o.minutes}분` : `${Math.floor(o.minutes / 60)}시간`,
});

export interface Participation {
  offer: Offer;
  status: OfferStatus;
  at: Date;
  /** 미지급 문의를 보냈는지 */
  inquired: boolean;
}

const inquiryAfterMs = 24 * 60 * 60 * 1000;

/** 이 시간이 지나도 확인 중이거나 지급이 안 됐으면 문의할 수 있다 */
export const canInquire = (p: Participation, now: Date) => !p.inquired && (p.status === 'rejected' || (p.status === 'pending' && now.getTime() - p.at.getTime() >= inquiryAfterMs));

export const participationOf = (list: readonly Participation[], id: string) => list.find((p) => p.offer.id === id);

/** 충전소에 보일 목록: 종류로 거르고, 받은 미션은 빼고, 참여한 미션은 아래로 보낸다 */
export function visibleOffers(offers: readonly Offer[], joined: readonly Participation[], { kind, sort = 'points' }: { kind?: OfferKind; sort?: OfferSort } = {}): Offer[] {
  const by = (a: Offer, b: Offer) => (sort === 'points' ? b.points - a.points : sort === 'easy' ? a.minutes - b.minutes : Number(b.isNew) - Number(a.isNew));
  const isJoined = (o: Offer) => Number(!!participationOf(joined, o.id));
  return offers.filter((o) => (!kind || o.kind === kind) && participationOf(joined, o.id)?.status !== 'granted').sort((a, b) => isJoined(a) - isJoined(b) || by(a, b));
}

const fresh = (offers: readonly Offer[], joined: readonly Participation[]) => offers.filter((o) => !participationOf(joined, o.id));
/** 아직 참여하지 않은 미션 포인트 합계 */
export const collectablePoints = (offers: readonly Offer[], joined: readonly Participation[]) => fresh(offers, joined).reduce((s, o) => s + o.points, 0);
/** 참여하지 않은 미션 중 포인트가 가장 큰 것. 없으면 null */
export const topOffer = (offers: readonly Offer[], joined: readonly Participation[]) => fresh(offers, joined).reduce<Offer | null>((best, o) => (!best || o.points > best.points ? o : best), null);
/** 참여하지 않은 미션 중 가장 큰 포인트 */
export const topOfferPoints = (offers: readonly Offer[], joined: readonly Participation[]) => fresh(offers, joined).reduce((m, o) => Math.max(m, o.points), 0);

/** 모자란 포인트를 미션 하나로 채울 수 있으면 그중 가장 빨리 끝나는 것. 시간이 같으면 포인트가 작은 쪽 */
export function offerToCover(offers: readonly Offer[], joined: readonly Participation[], shortage: number): Offer | null {
  return fresh(offers, joined).filter((o) => o.points >= shortage).sort((a, b) => a.minutes - b.minutes || a.points - b.points)[0] ?? null;
}

const installSteps = [
  '참여하기를 누르고 스토어에서 앱 설치',
  '설치한 앱을 한 번 열기',
  '덕분에로 돌아오면 확인해요',
];
const installCautions = [
  '예전에 설치한 적 있는 앱이면 지급되지 않아요',
  '설치 뒤 앱을 열지 않으면 확인되지 않아요',
];
const signUpSteps = ['참여하기를 누르고 광고주 페이지로 이동', '새 계정으로 회원가입', '가입을 마치면 확인해요'];
const signUpCautions = ['이미 가입한 적 있으면 지급되지 않아요'];

/** 시안 예시. 단가는 운영 기획의 광고주 최소 단가 안에서 골랐다 */
export const sampleOffers: readonly Offer[] = [
  offer({
    id: 'pet-insurance-quote',
    kind: 'finance',
    emoji: 'shield',
    tile: 'tileLilac',
    hint: '신청만 하면 돼요',
    title: '펫보험 무료 견적 받기',
    shortName: '펫보험 견적',
    advertiserWon: 10000,
    minutes: 3,
    steps: ['참여하기를 누르고 견적 페이지로 이동', '반려동물 정보와 연락처 입력', '견적 신청을 마치면 확인해요'],
    cautions: ['상담 전화가 올 수 있어요', '같은 번호로 신청한 적 있으면 지급되지 않아요'],
    payout: '보통 하루 안에 들어와요',
    isNew: true,
  }),
  offer({
    id: 'pet-mall-signup',
    kind: 'signUp',
    emoji: 'shopping-bags',
    tile: 'tileMint',
    hint: '가입하면 바로 들어와요',
    title: '반려용품몰 회원가입',
    shortName: '반려용품몰 가입',
    advertiserWon: 1000,
    minutes: 2,
    steps: signUpSteps,
    cautions: signUpCautions,
  }),
  offer({
    id: 'budget-app-install',
    kind: 'install',
    emoji: 'money-bag',
    tile: 'tilePowder',
    hint: '설치하고 열어 보면 돼요',
    title: '가계부 앱 설치하기',
    shortName: '가계부 앱 설치',
    advertiserWon: 200,
    minutes: 1,
    steps: installSteps,
    cautions: installCautions,
  }),
  offer({
    id: 'mobile-bank-account',
    kind: 'finance',
    emoji: 'money-bag',
    tile: 'tileYellow',
    hint: '계좌를 만들면 돼요',
    title: '모바일 은행 계좌 개설',
    shortName: '은행 계좌 개설',
    advertiserWon: 30000,
    minutes: 10,
    steps: ['참여하기를 누르고 은행 앱 설치', '본인 명의로 계좌 개설', '개설을 마치면 확인해요'],
    cautions: ['만 19세 이상만 참여할 수 있어요', '이미 이 은행 계좌가 있으면 지급되지 않아요'],
    payout: '보통 1~3일 걸려요',
  }),
  offer({
    id: 'vet-booking-signup',
    kind: 'signUp',
    emoji: 'dog',
    tile: 'tileSky',
    hint: '가입하면 바로 들어와요',
    title: '동물병원 예약 앱 회원가입',
    shortName: '병원 예약 앱 가입',
    advertiserWon: 1800,
    minutes: 2,
    steps: signUpSteps,
    cautions: signUpCautions,
    isNew: true,
  }),
  offer({
    id: 'pet-food-first-order',
    kind: 'shopping',
    emoji: 'bowl-with-spoon',
    tile: 'tileLatte',
    hint: '첫 구매하면 돼요',
    title: '사료 정기배송 첫 주문',
    shortName: '사료 첫 주문',
    advertiserWon: 5000,
    minutes: 5,
    steps: ['참여하기를 누르고 쇼핑몰로 이동', '1만 원 이상 첫 주문', '구매가 확정되면 확인해요'],
    cautions: ['주문을 취소하면 지급되지 않아요'],
    payout: '구매 확정 뒤 7일 안에 들어와요',
  }),
  offer({
    id: 'walk-app-install',
    kind: 'install',
    emoji: 'person-walking',
    tile: 'tileMint',
    hint: '설치하고 열어 보면 돼요',
    title: '산책 기록 앱 설치하기',
    shortName: '산책 앱 설치',
    advertiserWon: 200,
    minutes: 1,
    steps: installSteps,
    cautions: installCautions,
  }),
  offer({
    id: 'pet-survey',
    kind: 'engage',
    emoji: 'red-question-mark',
    tile: 'tileRose',
    hint: '설문에 답하면 돼요',
    title: '반려생활 설문 참여하기',
    shortName: '설문',
    advertiserWon: 500,
    minutes: 3,
    steps: ['참여하기를 누르고 설문 페이지로 이동', '질문 10개에 답하기', '제출하면 확인해요'],
    isNew: true,
  }),
  offer({
    id: 'convenience-app-install',
    kind: 'install',
    emoji: 'convenience-store',
    tile: 'tileRose',
    hint: '설치하고 열어 보면 돼요',
    title: '편의점 할인 앱 설치하기',
    shortName: '편의점 앱 설치',
    advertiserWon: 200,
    minutes: 1,
    steps: installSteps,
    cautions: installCautions,
  }),
];

const pastOffers: readonly Offer[] = [
  offer({
    id: 'past-delivery-signup',
    kind: 'signUp',
    emoji: 'cup-with-straw',
    tile: 'tileSky',
    hint: '가입하면 바로 들어와요',
    title: '카페 주문 앱 회원가입',
    advertiserWon: 1500,
    minutes: 2,
    steps: signUpSteps,
  }),
  offer({
    id: 'past-game-install',
    kind: 'install',
    emoji: 'television',
    tile: 'tileBlue',
    hint: '설치하고 열어 보면 돼요',
    title: 'OTT 앱 설치하기',
    advertiserWon: 200,
    minutes: 1,
    steps: installSteps,
  }),
];

/** '내 참여' 예시 */
export const sampleParticipations = (now: Date): Participation[] => {
  const ago = (hours: number) => new Date(now.getTime() - hours * 3_600_000);
  return [
    { offer: sampleOffers[2]!, status: 'pending', at: ago(5 / 60), inquired: false },
    { offer: pastOffers[0]!, status: 'granted', at: ago(27), inquired: false },
    { offer: pastOffers[1]!, status: 'rejected', at: ago(48), inquired: false },
  ];
};

/** 혜택 탭에서 먼저 보여 주는 개수 */
export const offerPreviewCount = 3;
