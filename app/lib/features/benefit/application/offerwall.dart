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

/// 포인트 충전소(오퍼월) 광고 1건
class Offer {
  const Offer({
    required this.emoji,
    required this.tile,
    required this.hint,
    required this.title,
    required this.advertiserWon,
  });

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
    emoji: EmojiAsset.shield,
    tile: AppColors.tileLilac,
    hint: '신청만 하면 돼요',
    title: '펫보험 무료 견적 받기',
    advertiserWon: 10000,
  ),
  Offer(
    emoji: EmojiAsset.shoppingBags,
    tile: AppColors.tileMint,
    hint: '가입하면 바로 들어와요',
    title: '반려용품몰 회원가입',
    advertiserWon: 1000,
  ),
  Offer(
    emoji: EmojiAsset.moneyBag,
    tile: AppColors.tilePowder,
    hint: '설치하고 열어 보면 돼요',
    title: '가계부 앱 설치하기',
    advertiserWon: 200,
  ),
];
