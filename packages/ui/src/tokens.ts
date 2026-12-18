/**
 * 색·모서리·간격 토큰. Flutter: app/lib/core/design/tokens.dart
 * 화면 코드에서는 값을 직접 쓰지 않고 이 이름(역할)을 쓴다.
 * 1주차에는 자주 쓰는 것만 옮겼다. 나머지는 4주차 화면 작업 때 옮긴다.
 */
export const colors = {
  // BRAND (tool/brand.py 로 바꾸는 구간)
  primary: '#F26B1D',
  primaryStrong: '#B25015',
  primaryDeep: '#83411C',
  primaryTint: '#FEF4EE',
  primarySoft: '#FDECE2',
  onPrimary: '#FFFFFF',
  inverse: '#55270C',

  // 중립
  ink: '#222222',
  sub: '#6B6B6B',
  placeholder: '#8A8A8A',
  bg: '#F4F4F4',
  surface: '#FFFFFF',
  line: '#EEEEEE',
  border: '#DDDDDD',

  // 상태
  affection: '#E0457B',
  danger: '#E5484D',
  success: '#1E9A64',
} as const;

export const radius = {
  chip: 10,
  input: 12,
  button: 14,
  tile: 16,
  cta: 16,
  card: 20,
  pill: 9999,
} as const;

export const space = {
  s4: 4,
  s8: 8,
  s12: 12,
  s16: 16,
  s20: 20,
  s24: 24,
  s32: 32,
  cardPad: 20,
  sectionGap: 44,
} as const;

export const size = {
  buttonHeight: 56,
  ctaHeight: 58,
  listRow: 64,
} as const;
