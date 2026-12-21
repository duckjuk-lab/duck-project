/**
 * 디자인 토큰. 이름과 값이 Flutter 의 app/lib/core/design/tokens.dart 와 같다 (packages/ui/test 가 비교한다).
 * 화면 코드에서는 값을 직접 쓰지 않고 이 이름(역할)을 쓴다. 숫자를 적으면 같은 테스트가 실패한다.
 */
export const colors = {
  // BRAND:START (tool/brand.py 가 다시 쓰는 구간)
  // 브랜드 기준색. 주 버튼, 강조 카드, 진행 바
  primary: '#F26B1D',
  // 누른 상태, 흰 바탕 위 브랜드색 글자
  primaryStrong: '#B25015',
  // 더 진한 단계 (브랜드 카드 위 겹친 요소)
  primaryDeep: '#83411C',
  // 아주 연한 바탕 (선택된 칸, 안내 박스)
  primaryTint: '#FEF4EE',
  // 연한 바탕 (아바타 원, 큰 그림 자리)
  primarySoft: '#FDECE2',
  // 브랜드색 채움 위 글자·아이콘
  onPrimary: '#FFFFFF',
  // 브랜드색 채움 위 보조 글자
  onPrimarySub: '#FFFFFF',
  // 어두운 강조 카드 (브랜드 색조의 아주 진한 색)
  inverse: '#55270C',
  // 어두운 강조 카드 안의 겹친 면
  inverseRaised: '#7B3D19',
  // 어두운 강조 카드 위 보조 글자
  onInverseSub: '#F4D8C8',
  // BRAND:END
  // 글자·바탕 (브랜드와 상관없는 중립색)
  ink: '#222222',
  // #767676 은 흰 바탕만 4.5:1 을 넘어서, 회색·연한 바탕에서도 넘도록 조금 진하게
  sub: '#6B6B6B',
  placeholder: '#8A8A8A',
  bg: '#F4F4F4',
  surface: '#FFFFFF',
  // 사진·그림 위에 얹는 반투명 흰 판
  surfaceTranslucent: '#FFFFFFF0',
  // 사진·그림 위 글자 밑에 까는 반투명 검정
  scrim: '#00000059',
  // 브랜드색이 아닌 채움(먹색, 정답·오답 원, 회색 원) 위 흰 글자·아이콘
  onFill: '#FFFFFF',
  tabInactive: '#3D404A',
  // 선·테두리
  line: '#EEEEEE',
  border: '#DDDDDD',
  borderSoft: '#E6E6E6',
  checkboxBorder: '#D0D0D0',
  dashed: '#D9D9D9',
  chevron: '#BDBDBD',
  bell: '#C4C4C4',
  // 상태
  // 애정도 (먹이 성장의 주황 막대와 구분되는 분홍 하트)
  affection: '#E0457B',
  affectionTint: '#FDE8F0',
  danger: '#E5484D',
  success: '#1E9A64',
  successText: '#1E7A53',
  wrong: '#D33A5A',
  wrongText: '#B42345',
  wrongTint: '#FDECEF',
  rightText: '#157A4D',
  rightTint: '#E8F6EF',
  // 다른 회사 브랜드색 (바꾸지 않는다)
  kakao: '#FEE500',
  kakaoLabel: '#000000D9',
  googleBorder: '#DADADA',
  // 마스코트(더기) 바탕
  mascotTint: '#FFF1C9',
  // 그림용 색: 아이콘·상품 타일 배경 (브랜드와 상관없는 파스텔)
  tileSky: '#E3F4FD',
  tileYellow: '#FFF6D6',
  tileMint: '#DDF2E8',
  tileRose: '#FCEBEB',
  tileBlue: '#EAF2FB',
  tilePowder: '#DDEBF7',
  tileLilac: '#F1ECF8',
  tileSage: '#EDF6EE',
  tileLatte: '#EFE6DD',
  // 그림용 색: 펫 방 (벽 아래 나무 바닥, 바닥 경계선, 러그)
  roomFloor: '#E9C9A0',
  roomFloorEdge: '#D6B086',
  roomRug: '#F4A38C',
} as const;

export type ColorName = keyof typeof colors;

/** 모서리 둥글기 */
export const radius = {
  checkbox: 7,
  chip: 10,
  input: 12,
  buttonSm: 12,
  tileSm: 12,
  button: 14,
  tile: 16,
  cta: 16,
  bubble: 16,
  bubbleTail: 4,
  cardSm: 18,
  card: 20,
  /** 펫 화면의 큰 버튼 (높이 96) */
  buttonLg: 22,
  cardLg: 24,
  /** 화면 가운데 큰 그림 자리 */
  art: 28,
  artLg: 32,
  /** 로그인 화면 로고 */
  logo: 36,
  /** 둥근 끝 (원, 알약 모양) */
  pill: 9999,
} as const;

/** 간격 단계. 단계는 이름이 곧 값이고, 화면 느낌을 정하는 값은 역할 이름으로 바꾼다 */
export const space = {
  s2: 2,
  s4: 4,
  s6: 6,
  s8: 8,
  s10: 10,
  s12: 12,
  s14: 14,
  s16: 16,
  s18: 18,
  s20: 20,
  s22: 22,
  s24: 24,
  s28: 28,
  s32: 32,
  s36: 36,
  s40: 40,
  s44: 44,
  s48: 48,
  s60: 60,
  /** 역할: 카드 안쪽 여백 */
  cardPad: 20,
  /** 역할: 섹션 사이 간격 */
  sectionGap: 44,
} as const;

/** 여러 화면에서 같이 쓰는 고정 크기 */
export const size = {
  buttonHeight: 56,
  ctaHeight: 58,
  /** 보조 버튼, 카드 안 큰 버튼 */
  buttonMd: 48,
  /** 카드 안 작은 주 버튼 */
  buttonSm: 44,
  /** 필터 칩 */
  chip: 36,
  /** 흐름 화면 헤더 높이 */
  header: 60,
  /** 헤더의 아이콘 버튼 (터치 영역 48) */
  iconButton: 48,
  /** 고르는 줄, 목록 추가 줄 높이 */
  listRow: 64,
  listThumb: 72,
  /** 목록 줄 앞 작은 이모지 타일 */
  tileSm: 40,
  /** 말풍선 옆 마스코트 원 */
  avatar: 40,
  /** 체크박스, 선택 표시 원 */
  check: 24,
} as const;

/** 아이콘 크기 단계 */
export const iconSize = { xs: 16, sm: 20, md: 22, lg: 24, xl: 28, xxl: 32 } as const;

/** 아이콘 선 굵기 (24 기준 그림) */
export const iconStroke = { light: 1.8, regular: 2, bold: 2.6, heavy: 3 } as const;

/** 선 두께. line 은 Flutter Border 의 기본 두께 */
export const stroke = { line: 1, checkbox: 1.5, selected: 2 } as const;

/** 애니메이션 시간 (ms) */
export const duration = { press: 120, feedHold: 150, fast: 200, sheetIn: 360, sheetOut: 260, hintHold: 1800 } as const;

/** 글자 크기. Flutter 의 AppFontSize 와 같다 (이름이 역할) */
export const fontSize = {
  /** 배지, 도장 아래 날짜, 주 버튼 안 보조 글 */
  caption2: 12,
  /** 메타 정보, 목록 보조 글 */
  caption: 13,
  label: 14,
  /** 본문 (기본) */
  body: 15,
  /** 목록 제목, 카드 안 버튼 */
  bodyLarge: 16,
  subtitle: 17,
  title5: 18,
  title4: 19,
  title3: 20,
  title2: 21,
  title1: 22,
  headline3: 23,
  headline2: 24,
  headline1: 26,
  display2: 30,
  display1: 34,
  /** 보상 화면의 큰 숫자 */
  hero: 44,
} as const;

/**
 * 휴대폰 글자 크기 설정을 따라 커지는 한도 (배).
 * 본문은 끝까지 따라가고, 이미 큰 글자(headline2 이상)는 1.5, 자리가 정해진 곳(탭 이름, 머리 제목, 출석 도장)은 토스 부품과 같은 1.35 에서 멈춘다.
 * 글자가 든 칸은 height 대신 minHeight 로 잡아 글자와 함께 늘어나게 한다.
 */
export const maxFontScale = { compact: 1.35, headline: 1.5 } as const;

/** 줄 높이 (글자 크기에 곱하는 배수) */
/** base 는 정하지 않았을 때의 값 (Flutter 머티리얼 기본 글자와 같은 1.43) */
export const leading = { base: 1.43, display: 1.2, tight: 1.35, normal: 1.45, relaxed: 1.6 } as const;

/** 글자 굵기. Flutter 의 AppFontWeight 와 같다 (화면 제목·큰 숫자·주 버튼은 heavy) */
export const weight = { regular: '400', medium: '500', semibold: '600', bold: '700', heavy: '800' } as const;

export type FontSize = keyof typeof fontSize;
export type Weight = keyof typeof weight;
export type Leading = keyof typeof leading;
