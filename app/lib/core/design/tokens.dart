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

/// 색. 화면 코드에서는 색 값을 직접 쓰지 않고 이 이름(역할)을 쓴다.
///
/// 테마를 바꿀 때는 아래 `BRAND` 블록만 바뀐다. 손으로 고치지 말고
/// `python3 tool/brand.py "#RRGGBB"` 로 다시 만들면 앱 아이콘·스플래시까지 함께 바뀐다.
abstract final class AppColors {
  // BRAND:START (tool/brand.py 가 다시 쓰는 구간)
  /// 브랜드 기준색. 주 버튼, 강조 카드, 진행 바
  static const primary = Color(0xFFF26B1D);

  /// 누른 상태, 흰 바탕 위 브랜드색 글자
  static const primaryStrong = Color(0xFFB25015);

  /// 더 진한 단계 (브랜드 카드 위 겹친 요소)
  static const primaryDeep = Color(0xFF83411C);

  /// 아주 연한 바탕 (선택된 칸, 안내 박스)
  static const primaryTint = Color(0xFFFEF4EE);

  /// 연한 바탕 (아바타 원, 큰 그림 자리)
  static const primarySoft = Color(0xFFFDECE2);

  /// 브랜드색 채움 위 글자·아이콘
  static const onPrimary = Color(0xFFFFFFFF);

  /// 브랜드색 채움 위 보조 글자
  static const onPrimarySub = Color(0xFFFFFFFF);

  /// 어두운 강조 카드 (브랜드 색조의 아주 진한 색)
  static const inverse = Color(0xFF55270C);

  /// 어두운 강조 카드 안의 겹친 면
  static const inverseRaised = Color(0xFF7B3D19);

  /// 어두운 강조 카드 위 보조 글자
  static const onInverseSub = Color(0xFFF4D8C8);
  // BRAND:END

  /// 글자·바탕 (브랜드와 상관없는 중립색)
  static const ink = Color(0xFF222222);
  // #767676 은 흰 바탕만 4.5:1 을 넘어서, 회색·연한 바탕에서도 넘도록 조금 진하게
  static const sub = Color(0xFF6B6B6B);
  static const placeholder = Color(0xFF8A8A8A);
  static const bg = Color(0xFFF4F4F4);
  static const surface = Color(0xFFFFFFFF);

  /// 사진·그림 위에 얹는 반투명 흰 판
  static const surfaceTranslucent = Color(0xF0FFFFFF);

  /// 사진·그림 위 글자 밑에 까는 반투명 검정
  static const scrim = Color(0x59000000);

  /// 브랜드색이 아닌 채움(먹색, 정답·오답 원, 회색 원) 위 흰 글자·아이콘
  static const onFill = Color(0xFFFFFFFF);

  static const tabInactive = Color(0xFF3D404A);

  /// 선·테두리
  static const line = Color(0xFFEEEEEE);
  static const border = Color(0xFFDDDDDD);
  static const borderSoft = Color(0xFFE6E6E6);
  static const checkboxBorder = Color(0xFFD0D0D0);
  static const dashed = Color(0xFFD9D9D9);
  static const chevron = Color(0xFFBDBDBD);
  static const bell = Color(0xFFC4C4C4);

  /// 상태
  /// 애정도 (먹이 성장의 주황 막대와 구분되는 분홍 하트)
  static const affection = Color(0xFFE0457B);
  static const affectionTint = Color(0xFFFDE8F0);

  static const danger = Color(0xFFE5484D);
  static const success = Color(0xFF1E9A64);
  static const successText = Color(0xFF1E7A53);
  static const wrong = Color(0xFFD33A5A);
  static const wrongText = Color(0xFFB42345);
  static const wrongTint = Color(0xFFFDECEF);
  static const rightText = Color(0xFF157A4D);
  static const rightTint = Color(0xFFE8F6EF);

  /// 다른 회사 브랜드색 (바꾸지 않는다)
  static const kakao = Color(0xFFFEE500);
  static const kakaoLabel = Color(0xD9000000);
  static const googleBorder = Color(0xFFDADADA);

  /// 마스코트(병아리) 바탕
  static const mascotTint = Color(0xFFFFF1C9);

  /// 그림용 색: 아이콘·상품 타일 배경 (브랜드와 상관없는 파스텔)
  static const tileSky = Color(0xFFE3F4FD);
  static const tileYellow = Color(0xFFFFF6D6);
  static const tileMint = Color(0xFFDDF2E8);
  static const tileRose = Color(0xFFFCEBEB);
  static const tileBlue = Color(0xFFEAF2FB);
  static const tilePowder = Color(0xFFDDEBF7);
  static const tileLilac = Color(0xFFF1ECF8);
  static const tileSage = Color(0xFFEDF6EE);
  static const tileLatte = Color(0xFFEFE6DD);

  /// 그림용 색: 펫 방 (벽 아래 나무 바닥, 바닥 경계선, 러그)
  static const roomFloor = Color(0xFFE9C9A0);
  static const roomFloorEdge = Color(0xFFD6B086);
  static const roomRug = Color(0xFFF4A38C);
}

/// 모서리 둥글기. 화면에서는 숫자 대신 역할 이름을 쓴다.
abstract final class AppRadius {
  /// 체크박스
  static const checkbox = 7.0;
  static const chip = 10.0;
  static const input = 12.0;

  /// 작은 버튼 (높이 48 이하)
  static const buttonSm = 12.0;

  /// 작은 이모지 타일 (40)
  static const tileSm = 12.0;
  static const button = 14.0;
  static const tile = 16.0;

  /// 화면 아래 큰 주 버튼
  static const cta = 16.0;

  /// 말풍선 (꼬리 쪽 모서리는 bubbleTail)
  static const bubble = 16.0;
  static const bubbleTail = 4.0;
  static const cardSm = 18.0;
  static const card = 20.0;

  /// 펫 화면의 큰 버튼 (높이 96)
  static const buttonLg = 22.0;
  static const cardLg = 24.0;

  /// 화면 가운데 큰 그림 자리 (160~180)
  static const art = 28.0;

  /// 화면 가운데 더 큰 그림 자리 (120~200, 보상 화면)
  static const artLg = 32.0;

  /// 로그인 화면 로고
  static const logo = 36.0;

  /// 둥근 끝 (원, 알약 모양)
  static const pill = 9999.0;
}

/// 간격 단계. 여백(EdgeInsets)과 사이 간격(SizedBox)은 숫자 대신 이 값을 쓴다.
/// 단계는 이름이 곧 값이라 바꾸지 않고, 화면의 느낌을 정하는 값은 아래 역할 이름으로 바꾼다.
abstract final class AppSpace {
  static const s2 = 2.0;
  static const s4 = 4.0;
  static const s6 = 6.0;
  static const s8 = 8.0;
  static const s10 = 10.0;
  static const s12 = 12.0;
  static const s14 = 14.0;
  static const s16 = 16.0;
  static const s18 = 18.0;
  static const s20 = 20.0;
  static const s22 = 22.0;
  static const s24 = 24.0;
  static const s28 = 28.0;
  static const s32 = 32.0;
  static const s36 = 36.0;
  static const s40 = 40.0;
  static const s44 = 44.0;
  static const s48 = 48.0;
  static const s60 = 60.0;

  /// 역할: 카드 안쪽 여백
  static const cardPad = s20;

  /// 역할: 섹션 사이 간격
  static const sectionGap = s44;
}

/// 여러 화면에서 같이 쓰는 고정 크기.
/// 한 화면에서만 쓰는 그림 크기·위치는 그 파일 아래 이름 있는 상수로 둔다.
abstract final class AppSize {
  /// 버튼 높이
  static const buttonHeight = 56.0;
  static const ctaHeight = 58.0;

  /// 보조 버튼, 카드 안 큰 버튼
  static const buttonMd = 48.0;

  /// 카드 안 작은 주 버튼
  static const buttonSm = 44.0;

  /// 필터 칩
  static const chip = 36.0;

  /// 흐름 화면 헤더 높이
  static const header = 60.0;

  /// 헤더의 아이콘 버튼 (터치 영역 48)
  static const iconButton = 48.0;

  /// 고르는 줄, 목록 추가 줄 높이
  static const listRow = 64.0;

  /// 목록 줄 앞 큰 그림
  static const listThumb = 72.0;

  /// 목록 줄 앞 작은 이모지 타일
  static const tileSm = 40.0;

  /// 말풍선 옆 마스코트 원
  static const avatar = 40.0;

  /// 체크박스, 선택 표시 원
  static const check = 24.0;
}

/// 아이콘(AppIcon) 크기 단계
abstract final class AppIconSize {
  /// 체크박스 안 체크
  static const xs = 16.0;

  /// 목록 끝 화살표, 작은 체크
  static const sm = 20.0;

  /// 헤더 종, 추가(+), 고른 항목 체크
  static const md = 22.0;

  /// 카드 안 아이콘, 큰 화살표
  static const lg = 24.0;

  /// 헤더 뒤로가기, 아래 탭
  static const xl = 28.0;

  /// MY 바로가기, 펫 화면 큰 버튼
  static const xxl = 32.0;
}

/// 아이콘(AppIcon) 선 굵기. 24 기준 그림이라 아이콘이 작을수록 실제 선은 얇아진다.
abstract final class AppIconStroke {
  /// 큰 아이콘(바로가기, 설정 줄)
  static const light = 1.8;

  /// 기본
  static const regular = 2.0;

  /// 고른 항목·푼 퀴즈 체크
  static const bold = 2.6;

  /// 작은 원·체크박스 안 체크 (16 이하)
  static const heavy = 3.0;
}

/// 선 두께
abstract final class AppStroke {
  /// 체크박스 테두리
  static const checkbox = 1.5;

  /// 고른 항목·정답·오답 테두리
  static const selected = 2.0;
}

/// 애니메이션 시간
abstract final class AppDuration {
  /// 누를 때 줄어드는 반응, 체크박스
  static const press = Duration(milliseconds: 120);

  /// 먹이 주기를 길게 누를 때 먹이가 하나씩 들어가는 간격
  static const feedHold = Duration(milliseconds: 150);

  /// 글자 바뀜, 화살표 돌기 같은 짧은 전환
  static const fast = Duration(milliseconds: 200);

  /// 아래에서 올라오는 화면(보상·퀴즈) 열기
  static const sheetIn = Duration(milliseconds: 360);

  /// 아래에서 올라오는 화면 닫기
  static const sheetOut = Duration(milliseconds: 260);

  /// 처음에 펼쳐 보였다가 접히는 안내 (화면 모음 `목록` 손잡이)
  static const hintHold = Duration(milliseconds: 1800);
}

/// 글자 크기 단계. 화면에서는 숫자 대신 이 이름을 쓴다.
/// 단계 값을 바꾸면 그 단계를 쓰는 모든 글자가 함께 바뀐다.
abstract final class AppFontSize {
  /// 배지, 아주 작은 보조 글자
  static const caption2 = 12.0;

  /// 캡션, 날짜·메타 정보
  static const caption = 13.0;

  /// 보조 본문, 작은 버튼
  static const label = 14.0;

  /// 본문
  static const body = 15.0;

  /// 큰 본문, 중간 버튼
  static const bodyLarge = 16.0;

  /// 목록 제목, 큰 버튼
  static const subtitle = 17.0;

  /// 흐름 화면 제목, 목록 큰 제목
  static const title5 = 18.0;

  /// 카드·섹션 제목, 주 버튼
  static const title4 = 19.0;

  /// 시트 제목, 탭 화면 소제목
  static const title3 = 20.0;

  /// 펫 이름, 안내 카드 제목
  static const title2 = 21.0;

  /// 상품 이름 (쿠폰)
  static const title1 = 22.0;

  /// 섹션 큰 제목
  static const headline3 = 23.0;

  /// 탭 화면 제목, 퀴즈 문제
  static const headline2 = 24.0;

  /// 온보딩 화면 제목, 강조 카드 숫자
  static const headline1 = 26.0;

  /// 큰 숫자 (포인트), 보상 화면 제목
  static const display2 = 30.0;

  /// 로그인 화면 서비스 이름
  static const display1 = 34.0;

  /// 광고 보너스 큰 숫자
  static const hero = 44.0;
}

/// 줄 높이 (글자 크기에 곱하는 배수)
abstract final class AppLeading {
  /// 큰 숫자
  static const display = 1.2;

  /// 제목, 두 줄짜리 큰 글자
  static const tight = 1.35;

  /// 본문, 안내 문구
  static const normal = 1.45;

  /// 길게 읽는 글 (공지 본문, 설명)
  static const relaxed = 1.6;
}

/// 글꼴은 Pretendard 하나, 자간 -0.02em.
abstract final class AppText {
  static const family = 'Pretendard';

  static TextStyle of(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.ink,
    double? leading,
    double letterSpacingEm = -0.02,
  }) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: leading,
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
