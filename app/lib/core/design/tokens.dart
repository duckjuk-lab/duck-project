import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 상태바는 투명(화면 배경이 비침), 아래 내비게이션 바는 흰색, 아이콘은 진하게
const appOverlayStyle = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Color(0xFFFFFFFF),
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarDividerColor: Color(0x00000000),
);

/// 시안 tokens.json 을 옮긴 값. 화면 코드에서는 색·크기를 직접 쓰지 않고 여기 값을 쓴다.
abstract final class AppColors {
  static const primary = Color(0xFF4B5CF0);
  static const primaryStrong = Color(0xFF3D4FE0);
  static const primaryDeep = Color(0xFF2F3FC4);
  static const primaryTint = Color(0xFFEEF0FE);
  static const onPrimarySub = Color(0xFFE3E6FD);
  static const mascotTint = Color(0xFFFFF1C9);
  static const ink = Color(0xFF222222);
  // #767676 은 흰 바탕만 4.5:1 을 넘어서, 회색·연보라 바탕에서도 넘도록 조금 진하게
  static const sub = Color(0xFF6B6B6B);
  static const bg = Color(0xFFF4F4F4);
  static const line = Color(0xFFEEEEEE);
  static const surface = Color(0xFFFFFFFF);
  static const navy = Color(0xFF0A0A55);
  static const tabInactive = Color(0xFF3D404A);
  static const danger = Color(0xFFE5484D);
  static const success = Color(0xFF1E9A64);

  // 토큰에는 없지만 시안에 쓰인 보조 색
  static const successText = Color(0xFF1E7A53);
  static const chevron = Color(0xFFBDBDBD);
  static const placeholder = Color(0xFF8A8A8A);
  static const border = Color(0xFFDDDDDD);
  static const borderSoft = Color(0xFFE6E6E6);
  static const checkboxBorder = Color(0xFFD0D0D0);
  static const dashed = Color(0xFFD9D9D9);
  static const bell = Color(0xFFC4C4C4);
  static const navySide = Color(0xFF1B1B7A);
  static const navySub = Color(0xFFC9C9F2);
  static const kakao = Color(0xFFFEE500);
  static const wrong = Color(0xFFD33A5A);
  static const wrongText = Color(0xFFB42345);
  static const wrongTint = Color(0xFFFDECEF);
  static const rightText = Color(0xFF157A4D);
  static const rightTint = Color(0xFFE8F6EF);

  /// 아이콘·상품 타일 배경 (시안에서 쓴 연한 색들)
  static const tileSky = Color(0xFFE3F4FD);
  static const tileYellow = Color(0xFFFFF6D6);
  static const tileMint = Color(0xFFDDF2E8);
  static const tileRose = Color(0xFFFCEBEB);
  static const tileBlue = Color(0xFFEAF2FB);
  static const tilePowder = Color(0xFFDDEBF7);
  static const tileLilac = Color(0xFFF1ECF8);
  static const tileSage = Color(0xFFEDF6EE);
  static const tileLatte = Color(0xFFEFE6DD);
}

abstract final class AppRadius {
  static const chip = 10.0;
  static const input = 12.0;
  static const button = 14.0;
  static const tile = 16.0;
  static const cardSm = 18.0;
  static const card = 20.0;
  static const cardLg = 24.0;
  static const pill = 9999.0;
}

abstract final class AppSpace {
  static const screenX = 16.0;
  static const cardPad = 20.0;
  static const sectionGap = 44.0;
  static const rowGap = 14.0;
}

abstract final class AppSize {
  static const buttonHeight = 56.0;
  static const ctaHeight = 58.0;
  static const listThumb = 72.0;
}

/// 글꼴은 Pretendard 하나, 자간 -0.02em.
abstract final class AppText {
  static const family = 'Pretendard';

  static TextStyle of(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double? lineHeight,
    double letterSpacingEm = -0.02,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: lineHeight == null ? null : lineHeight / size,
      letterSpacing: size * letterSpacingEm,
    );
  }
}

/// CSS font-weight 와 같은 이름
abstract final class W {
  static const regular = FontWeight.w400;
  static const medium = FontWeight.w500;
  static const semibold = FontWeight.w600;
  static const bold = FontWeight.w700;
  static const heavy = FontWeight.w800;
}
