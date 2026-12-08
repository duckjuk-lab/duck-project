import 'package:flutter/widgets.dart';

/// 시안의 임시 이모지 에셋 (Fluent Emoji, MIT). 실제 캐릭터·상품 이미지가 나오면 교체한다.
/// SVG 원본은 tool/render_emoji.sh 로 PNG 1x/2x/3x 로 변환해 둔다.
enum EmojiAsset {
  airplane('airplane'),
  babyChick('baby-chick'),
  billedCap('billed-cap'),
  bone('bone'),
  bowlWithSpoon('bowl-with-spoon'),
  catFace('cat-face'),
  convenienceStore('convenience-store'),
  cupWithStraw('cup-with-straw'),
  cutOfMeat('cut-of-meat'),
  dogFace('dog-face'),
  dog('dog'),
  duck('duck'),
  hotBeverage('hot-beverage'),
  moneyBag('money-bag'),
  personWalking('person-walking'),
  pill('pill'),
  pottedPlant('potted-plant'),
  poultryLeg('poultry-leg'),
  redQuestionMark('red-question-mark'),
  scarf('scarf'),
  shield('shield'),
  shoppingBags('shopping-bags'),
  spiralCalendar('spiral-calendar'),
  tShirt('t-shirt'),
  teddyBear('teddy-bear'),
  television('television'),
  ticket('ticket'),
  window('window'),
  wrappedGift('wrapped-gift');

  const EmojiAsset(this.file);
  final String file;

  String get path => 'assets/emoji/$file.png';
}

class Emoji extends StatelessWidget {
  const Emoji(this.asset, {super.key, required this.size, this.semanticLabel});

  final EmojiAsset asset;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset.path,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
