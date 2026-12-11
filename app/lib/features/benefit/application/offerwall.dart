import 'package:flutter/widgets.dart';

import '../../../core/design/emoji.dart';
import '../../../core/design/tokens.dart';

/// 오퍼월 광고 1건에서 우리 몫 (광고주 단가의 60%)
const offerOurShare = 0.6;

/// 우리 몫 중 유저에게 주는 포인트 비율 (70%). 오퍼월은 포인트만 준다.
const offerUserShare = 0.7;

/// 광고주 단가(원) → 유저가 받는 포인트 (1P = 1원)
int offerUserPoints(int advertiserWon) =>
    (advertiserWon * offerOurShare * offerUserShare).round();

/// 오퍼월 미션 종류 (운영 기획의 광고주 최소 단가 구분)
enum OfferKind {
  install('앱 설치'),
  signUp('회원가입'),
  finance('금융·보험');

  const OfferKind(this.label);
  final String label;
}

/// 포인트 충전소(오퍼월) 광고 1건
class Offer {
  const Offer({
    required this.kind,
    required this.emoji,
    required this.tile,
    required this.hint,
    required this.title,
    required this.advertiserWon,
  });

  final OfferKind kind;
  final EmojiAsset emoji;
  final Color tile;
  final String hint;
  final String title;

  /// 광고주가 내는 단가 (원)
  final int advertiserWon;

  int get points => offerUserPoints(advertiserWon);
}

/// 시안 예시. 실제 목록·포인트는 오퍼월사(API 또는 SDK)에서 온다.
/// 단가는 운영 기획의 광고주 최소 단가 (설치 200원, 회원가입 750~1,800원, 금융 5,000~30,000원) 안에서 골랐다.
const sampleOffers = [
  Offer(
    kind: OfferKind.finance,
    emoji: EmojiAsset.shield,
    tile: AppColors.tileLilac,
    hint: '신청만 하면 돼요',
    title: '펫보험 무료 견적 받기',
    advertiserWon: 10000,
  ),
  Offer(
    kind: OfferKind.signUp,
    emoji: EmojiAsset.shoppingBags,
    tile: AppColors.tileMint,
    hint: '가입하면 바로 들어와요',
    title: '반려용품몰 회원가입',
    advertiserWon: 1000,
  ),
  Offer(
    kind: OfferKind.install,
    emoji: EmojiAsset.moneyBag,
    tile: AppColors.tilePowder,
    hint: '설치하고 열어 보면 돼요',
    title: '가계부 앱 설치하기',
    advertiserWon: 200,
  ),
  Offer(
    kind: OfferKind.finance,
    emoji: EmojiAsset.moneyBag,
    tile: AppColors.tileYellow,
    hint: '계좌를 만들면 돼요',
    title: '모바일 은행 계좌 개설',
    advertiserWon: 30000,
  ),
  Offer(
    kind: OfferKind.signUp,
    emoji: EmojiAsset.dog,
    tile: AppColors.tileSky,
    hint: '가입하면 바로 들어와요',
    title: '동물병원 예약 앱 회원가입',
    advertiserWon: 1800,
  ),
  Offer(
    kind: OfferKind.install,
    emoji: EmojiAsset.personWalking,
    tile: AppColors.tileMint,
    hint: '설치하고 열어 보면 돼요',
    title: '산책 기록 앱 설치하기',
    advertiserWon: 200,
  ),
  Offer(
    kind: OfferKind.install,
    emoji: EmojiAsset.convenienceStore,
    tile: AppColors.tileRose,
    hint: '설치하고 열어 보면 돼요',
    title: '편의점 할인 앱 설치하기',
    advertiserWon: 200,
  ),
];

/// 혜택 탭에서 먼저 보여 주는 개수
const offerPreviewCount = 3;
