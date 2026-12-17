import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';
import '../../onboarding/application/age.dart';
import '../../onboarding/application/real_pet.dart';

/// 오퍼월 광고 1건에서 우리 몫 (광고주 단가의 60%)
const offerOurShare = 0.6;

/// 우리 몫 중 유저에게 주는 포인트 비율 (70%). 오퍼월은 포인트만 준다.
const offerUserShare = 0.7;

/// 광고주 단가(원) → 유저가 받는 포인트 (1P = 1원)
int offerUserPoints(int advertiserWon) =>
    (advertiserWon * offerOurShare * offerUserShare).round();

/// 오퍼월 미션 종류
enum OfferKind {
  install('앱 설치'),
  signUp('회원가입'),
  finance('금융·보험'),
  shopping('쇼핑'),
  engage('참여형');

  const OfferKind(this.label);
  final String label;
}

/// 충전소 목록 정렬
enum OfferSort {
  points('포인트 높은 순'),
  easy('빨리 끝나는 순'),
  latest('새로 들어온 순');

  const OfferSort(this.label);
  final String label;
}

/// 포인트 충전소(오퍼월) 광고 1건
class Offer {
  const Offer({
    required this.id,
    required this.kind,
    required this.emoji,
    required this.tile,
    required this.hint,
    required this.title,
    required this.advertiserWon,
    required this.minutes,
    required this.steps,
    this.cautions = const [],
    this.payout = '보통 10분 안에 들어와요',
    this.isNew = false,
    this.shortName,
    this.adultOnly = false,
    this.forPetOwners = false,
  });

  final String id;
  final OfferKind kind;
  final EmojiAsset emoji;
  final Color tile;
  final String hint;
  final String title;

  /// 광고주가 내는 단가 (원)
  final int advertiserWon;

  /// 예상 소요 시간 (분)
  final int minutes;

  /// 참여 방법 (1-2-3 단계)
  final List<String> steps;

  /// 지급되지 않는 경우 등 주의사항
  final List<String> cautions;

  /// 지급 예상 시간 안내
  final String payout;

  /// 새로 들어온 미션
  final bool isNew;

  /// 말풍선처럼 좁은 곳에 쓰는 짧은 이름 (`펫보험 견적 하나면 바로 모여요`)
  final String? shortName;

  /// 성인 미션 (금융 외에 성인만 할 수 있는 것: 주류·만남 등). 오퍼월사 연동 때 그쪽 연령 정보로 채운다.
  final bool adultOnly;

  /// 반려인에게 맞는 미션 (펫보험·사료·용품·병원·산책). 반려동물과 사는 사람에게 먼저 보인다.
  final bool forPetOwners;

  /// 청소년(만 14~18세)에게 숨긴다: 금융(보험·카드·대출)과 성인 미션 (확정안 #11)
  bool get forAdultsOnly => adultOnly || kind == OfferKind.finance;

  String get short => shortName ?? title;

  int get points => offerUserPoints(advertiserWon);

  String get minutesLabel => minutes < 60 ? '$minutes분' : '${minutes ~/ 60}시간';
}

/// 참여 상태
enum OfferStatus {
  /// 확인 중 (콜백 기다림)
  pending('확인 중'),

  /// 지급 완료
  granted('받음'),

  /// 광고사가 조건 미달로 판단
  rejected('지급 안 됨');

  const OfferStatus(this.label);
  final String label;
}

/// 내 참여 1건
class OfferParticipation {
  const OfferParticipation({
    required this.offer,
    required this.status,
    required this.at,
    this.inquired = false,
  });

  final Offer offer;
  final OfferStatus status;
  final DateTime at;

  /// 미지급 문의를 보냈는지
  final bool inquired;

  /// 이 시간이 지나도 확인 중이면 문의할 수 있다
  static const inquiryAfter = Duration(hours: 24);

  bool canInquire(DateTime now) =>
      !inquired &&
      (status == OfferStatus.rejected ||
          (status == OfferStatus.pending &&
              now.difference(at) >= inquiryAfter));

  OfferParticipation copyWith({OfferStatus? status, bool? inquired}) =>
      OfferParticipation(
        offer: offer,
        status: status ?? this.status,
        at: at,
        inquired: inquired ?? this.inquired,
      );
}

class OfferwallState {
  const OfferwallState({
    this.consented = false,
    this.participations = const [],
    this.saved = const {},
  });

  /// 광고 ID 제3자 제공 동의 (첫 참여 때 1회)
  final bool consented;

  /// 최근 참여가 앞
  final List<OfferParticipation> participations;

  /// 나중에 하려고 찜한 미션 id (기획서 3-3 미션 찜).
  /// 개발 제안 (논의 필요): 이 휴대폰에만 둔다. 참여하면 찜 목록에서 저절로 빠진다(목록에서 참여한 미션은 아래로 가고 찜 표시 대신 상태가 보인다).
  final Set<String> saved;

  bool isSaved(String offerId) => saved.contains(offerId);

  OfferParticipation? participationOf(String offerId) {
    for (final p in participations) {
      if (p.offer.id == offerId) return p;
    }
    return null;
  }

  OfferwallState copyWith({
    bool? consented,
    List<OfferParticipation>? participations,
    Set<String>? saved,
  }) => OfferwallState(
    consented: consented ?? this.consented,
    participations: participations ?? this.participations,
    saved: saved ?? this.saved,
  );
}

/// 충전소 상태. 서버 연동 전에는 예시 참여 내역으로 시작한다.
/// 연동 뒤: 목록은 Edge Function `offerwall-list`, 참여는 RPC `start_offer`,
/// 상태는 `offer_clicks` 에서 읽는다.
class OfferwallController extends Notifier<OfferwallState> {
  @override
  OfferwallState build() => OfferwallState(
    participations: sampleParticipations(ref.read(clockProvider)()),
  );

  void consent() => state = state.copyWith(consented: true);

  /// 참여 시작. 지금은 바로 '확인 중' 으로 둔다.
  void start(Offer offer, DateTime now) {
    if (state.participationOf(offer.id) != null) return;
    state = state.copyWith(
      participations: [
        OfferParticipation(offer: offer, status: OfferStatus.pending, at: now),
        ...state.participations,
      ],
    );
  }

  /// 찜하기 / 찜 빼기. 찜했으면 true.
  bool toggleSave(String offerId) {
    final saved = state.isSaved(offerId);
    state = state.copyWith(
      saved: saved
          ? (Set.of(state.saved)..remove(offerId))
          : {...state.saved, offerId},
    );
    return !saved;
  }

  void inquire(String offerId) {
    state = state.copyWith(
      participations: [
        for (final p in state.participations)
          p.offer.id == offerId ? p.copyWith(inquired: true) : p,
      ],
    );
  }
}

final offerwallProvider = NotifierProvider<OfferwallController, OfferwallState>(
  OfferwallController.new,
);

/// 충전소에 보일 목록: 종류로 거르고, 받은 미션은 빼고, 참여한 미션은 아래로 보낸다.
List<Offer> visibleOffers(
  List<Offer> offers,
  OfferwallState state, {
  OfferKind? kind,
  OfferSort sort = OfferSort.points,
  bool petFirst = false,
  bool savedOnly = false,
}) {
  int bySort(Offer a, Offer b) => switch (sort) {
    OfferSort.points => b.points.compareTo(a.points),
    OfferSort.easy => a.minutes.compareTo(b.minutes),
    OfferSort.latest => (b.isNew ? 1 : 0).compareTo(a.isNew ? 1 : 0),
  };

  final list = [
    for (final o in offers)
      if ((kind == null || o.kind == kind) &&
          (!savedOnly || state.isSaved(o.id)) &&
          state.participationOf(o.id)?.status != OfferStatus.granted)
        o,
  ];
  // 정렬 기준이 같으면 원래 순서 유지
  final order = {for (final (i, o) in offers.indexed) o.id: i};
  list.sort((a, b) {
    final joinedA = state.participationOf(a.id) != null ? 1 : 0;
    final joinedB = state.participationOf(b.id) != null ? 1 : 0;
    if (joinedA != joinedB) return joinedA.compareTo(joinedB);
    if (petFirst && a.forPetOwners != b.forPetOwners) {
      return a.forPetOwners ? -1 : 1;
    }
    final s = bySort(a, b);
    return s != 0 ? s : order[a.id]!.compareTo(order[b.id]!);
  });
  return list;
}

/// 반려인 맞춤 정렬을 쓸지 (함께 사는 반려동물이 있다고 답했으면). 기획서 3-3.
final petFirstProvider = Provider<bool>(
  (ref) => ref.watch(realPetProvider)?.hasPet ?? false,
);

/// 아직 참여하지 않은 미션 포인트 합계 ("지금 모을 수 있는 포인트")
int collectablePoints(List<Offer> offers, OfferwallState state) => [
  for (final o in offers)
    if (state.participationOf(o.id) == null) o.points,
].fold(0, (a, b) => a + b);

/// 참여하지 않은 미션 중 가장 큰 포인트 (홈 "미션 하나에 최대 nP" 안내)
int topOfferPoints(List<Offer> offers, OfferwallState state) => [
  for (final o in offers)
    if (state.participationOf(o.id) == null) o.points,
].fold(0, (a, b) => a > b ? a : b);

/// 아직 참여하지 않은 미션 중 보상이 가장 큰 것. 없으면 null.
Offer? topOffer(List<Offer> offers, OfferwallState state) {
  Offer? best;
  for (final o in offers) {
    if (state.participationOf(o.id) != null) continue;
    if (best == null || o.points > best.points) best = o;
  }
  return best;
}

/// 모자란 포인트를 미션 하나로 채울 수 있으면 그중 가장 빨리 끝나는 것 (교환 화면 안내).
/// 걸리는 시간이 같으면 포인트가 작은 쪽(부담이 적은 미션)을 고른다.
Offer? offerToCover(List<Offer> offers, OfferwallState state, int shortage) {
  Offer? best;
  for (final o in offers) {
    if (state.participationOf(o.id) != null || o.points < shortage) continue;
    if (best == null ||
        o.minutes < best.minutes ||
        (o.minutes == best.minutes && o.points < best.points)) {
      best = o;
    }
  }
  return best;
}

const _installSteps = [
  '참여하기를 누르고 스토어에서 앱 설치',
  '설치한 앱을 한 번 열기',
  '덕분에로 돌아오면 확인해요',
];
const _installCautions = [
  '예전에 설치한 적 있는 앱이면 지급되지 않아요',
  '설치 뒤 앱을 열지 않으면 확인되지 않아요',
];
const _signUpSteps = ['참여하기를 누르고 광고주 페이지로 이동', '새 계정으로 회원가입', '가입을 마치면 확인해요'];
const _signUpCautions = ['이미 가입한 적 있으면 지급되지 않아요'];

/// 시안 예시. 실제 목록·포인트는 오퍼월사 API 에서 온다.
/// 단가는 운영 기획의 광고주 최소 단가 (설치 200원, 회원가입 750~1,800원, 금융 5,000~30,000원) 안에서 골랐다.
/// 지금 사용자에게 보여도 되는 미션. 청소년일 수 있으면(출생연도를 모를 때 포함) 금융·성인 미션을 뺀다.
final ageOffersProvider = Provider<List<Offer>>((ref) {
  if (!ref.watch(maybeMinorProvider)) return sampleOffers;
  return [
    for (final o in sampleOffers)
      if (!o.forAdultsOnly) o,
  ];
});

const sampleOffers = [
  Offer(
    id: 'pet-insurance-quote',
    forPetOwners: true,
    kind: OfferKind.finance,
    emoji: EmojiAsset.shield,
    tile: AppColors.tileLilac,
    hint: '신청만 하면 돼요',
    title: '펫보험 무료 견적 받기',
    shortName: '펫보험 견적',
    advertiserWon: 10000,
    minutes: 3,
    steps: ['참여하기를 누르고 견적 페이지로 이동', '반려동물 정보와 연락처 입력', '견적 신청을 마치면 확인해요'],
    cautions: ['상담 전화가 올 수 있어요', '같은 번호로 신청한 적 있으면 지급되지 않아요'],
    payout: '보통 하루 안에 들어와요',
    isNew: true,
  ),
  Offer(
    id: 'pet-mall-signup',
    forPetOwners: true,
    kind: OfferKind.signUp,
    emoji: EmojiAsset.shoppingBags,
    tile: AppColors.tileMint,
    hint: '가입하면 바로 들어와요',
    title: '반려용품몰 회원가입',
    shortName: '반려용품몰 가입',
    advertiserWon: 1000,
    minutes: 2,
    steps: _signUpSteps,
    cautions: _signUpCautions,
  ),
  Offer(
    id: 'budget-app-install',
    kind: OfferKind.install,
    emoji: EmojiAsset.moneyBag,
    tile: AppColors.tilePowder,
    hint: '설치하고 열어 보면 돼요',
    title: '가계부 앱 설치하기',
    shortName: '가계부 앱 설치',
    advertiserWon: 200,
    minutes: 1,
    steps: _installSteps,
    cautions: _installCautions,
  ),
  Offer(
    id: 'mobile-bank-account',
    kind: OfferKind.finance,
    emoji: EmojiAsset.moneyBag,
    tile: AppColors.tileYellow,
    hint: '계좌를 만들면 돼요',
    title: '모바일 은행 계좌 개설',
    shortName: '은행 계좌 개설',
    advertiserWon: 30000,
    minutes: 10,
    steps: ['참여하기를 누르고 은행 앱 설치', '본인 명의로 계좌 개설', '개설을 마치면 확인해요'],
    cautions: ['만 19세 이상만 참여할 수 있어요', '이미 이 은행 계좌가 있으면 지급되지 않아요'],
    payout: '보통 1~3일 걸려요',
  ),
  Offer(
    id: 'vet-booking-signup',
    forPetOwners: true,
    kind: OfferKind.signUp,
    emoji: EmojiAsset.dog,
    tile: AppColors.tileSky,
    hint: '가입하면 바로 들어와요',
    title: '동물병원 예약 앱 회원가입',
    shortName: '병원 예약 앱 가입',
    advertiserWon: 1800,
    minutes: 2,
    steps: _signUpSteps,
    cautions: _signUpCautions,
    isNew: true,
  ),
  Offer(
    id: 'pet-food-first-order',
    forPetOwners: true,
    kind: OfferKind.shopping,
    emoji: EmojiAsset.bowlWithSpoon,
    tile: AppColors.tileLatte,
    hint: '첫 구매하면 돼요',
    title: '사료 정기배송 첫 주문',
    shortName: '사료 첫 주문',
    advertiserWon: 5000,
    minutes: 5,
    steps: ['참여하기를 누르고 쇼핑몰로 이동', '1만 원 이상 첫 주문', '구매가 확정되면 확인해요'],
    cautions: ['주문을 취소하면 지급되지 않아요'],
    payout: '구매 확정 뒤 7일 안에 들어와요',
  ),
  Offer(
    id: 'walk-app-install',
    forPetOwners: true,
    kind: OfferKind.install,
    emoji: EmojiAsset.personWalking,
    tile: AppColors.tileMint,
    hint: '설치하고 열어 보면 돼요',
    title: '산책 기록 앱 설치하기',
    shortName: '산책 앱 설치',
    advertiserWon: 200,
    minutes: 1,
    steps: _installSteps,
    cautions: _installCautions,
  ),
  Offer(
    id: 'pet-survey',
    forPetOwners: true,
    kind: OfferKind.engage,
    emoji: EmojiAsset.redQuestionMark,
    tile: AppColors.tileRose,
    hint: '설문에 답하면 돼요',
    title: '반려생활 설문 참여하기',
    shortName: '설문',
    advertiserWon: 500,
    minutes: 3,
    steps: ['참여하기를 누르고 설문 페이지로 이동', '질문 10개에 답하기', '제출하면 확인해요'],
    isNew: true,
  ),
  Offer(
    id: 'convenience-app-install',
    kind: OfferKind.install,
    emoji: EmojiAsset.convenienceStore,
    tile: AppColors.tileRose,
    hint: '설치하고 열어 보면 돼요',
    title: '편의점 할인 앱 설치하기',
    shortName: '편의점 앱 설치',
    advertiserWon: 200,
    minutes: 1,
    steps: _installSteps,
    cautions: _installCautions,
  ),
];

/// 서버 연동 전 '내 참여' 예시 (목록에 없는 지난 미션)
List<OfferParticipation> sampleParticipations(DateTime now) => [
  OfferParticipation(
    offer: sampleOffers[2],
    status: OfferStatus.pending,
    at: now.subtract(const Duration(minutes: 5)),
  ),
  OfferParticipation(
    offer: _pastOffers[0],
    status: OfferStatus.granted,
    at: now.subtract(const Duration(days: 1, hours: 3)),
  ),
  OfferParticipation(
    offer: _pastOffers[1],
    status: OfferStatus.rejected,
    at: now.subtract(const Duration(days: 2)),
  ),
];

const _pastOffers = [
  Offer(
    id: 'past-delivery-signup',
    kind: OfferKind.signUp,
    emoji: EmojiAsset.cupWithStraw,
    tile: AppColors.tileSky,
    hint: '가입하면 바로 들어와요',
    title: '카페 주문 앱 회원가입',
    advertiserWon: 1500,
    minutes: 2,
    steps: _signUpSteps,
  ),
  Offer(
    id: 'past-game-install',
    kind: OfferKind.install,
    emoji: EmojiAsset.television,
    tile: AppColors.tileBlue,
    hint: '설치하고 열어 보면 돼요',
    title: 'OTT 앱 설치하기',
    advertiserWon: 200,
    minutes: 1,
    steps: _installSteps,
  ),
];

/// 혜택 탭에서 먼저 보여 주는 개수
const offerPreviewCount = 3;
