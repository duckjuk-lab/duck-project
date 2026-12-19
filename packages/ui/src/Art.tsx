import type { ReactElement } from 'react';
import { View } from 'react-native';
import Svg, { Circle, Ellipse, G, Path, Rect } from 'react-native-svg';
import { colors } from './tokens';

/**
 * 그림 색. 모든 그림이 이 색만 쓴다: 같은 물감으로 그려야 한 세트로 보인다.
 * 바탕색 하나 + 한 단계 진한 그늘 + 흰 하이라이트, 외곽선 없음.
 */
const paint = {
  orange: colors.primary,
  orangeDeep: '#D4540F',
  cream: '#FFE3C2',
  yellow: '#FFCB45',
  yellowDeep: '#F2AC1E',
  blue: '#5AA9F0',
  blueDeep: '#3A86D0',
  blueSoft: '#CFE6FB',
  green: '#4DBD8B',
  greenDeep: '#2F9A6C',
  brown: '#8A5230',
  brownSoft: '#A5683F',
  rose: '#FF9E8C',
  ink: '#3A2A20',
  white: '#FFFFFF',
  paper: '#FFF8F1',
} as const;

/** 48x48 그림. 새 그림을 넣을 때는 사방 4 여백을 지킨다 */
const arts = {
  gift: (
    <>
      <Path d="M24 14c-3-8-12-9-12-4 0 4 7 4 12 4zM24 14c3-8 12-9 12-4 0 4-7 4-12 4z" fill={paint.yellowDeep} />
      <Rect x="8" y="20" width="32" height="23" rx="5" fill={paint.orange} />
      <Path d="M8 22h32v4H8z" fill={paint.orangeDeep} />
      <Rect x="5" y="13" width="38" height="10" rx="4" fill={paint.orange} />
      <Path d="M20 13h8v30h-8z" fill={paint.yellow} />
      <Path d="M20 23h8v3h-8z" fill={paint.yellowDeep} />
    </>
  ),
  calendar: (
    <>
      <Rect x="6" y="9" width="36" height="34" rx="8" fill={paint.cream} />
      <Path d="M6 20v-3a8 8 0 0 1 8-8h20a8 8 0 0 1 8 8v3z" fill={paint.orange} />
      <Rect x="14" y="5" width="4" height="9" rx="2" fill={paint.brown} />
      <Rect x="30" y="5" width="4" height="9" rx="2" fill={paint.brown} />
      <Path d="M16.5 31.5l5.5 5.5 10-11" stroke={paint.orange} strokeWidth={4.5} strokeLinecap="round" strokeLinejoin="round" fill="none" />
    </>
  ),
  quiz: (
    <>
      <Path d="M14 6h20a9 9 0 0 1 9 9v13a9 9 0 0 1-9 9H24l-9 7v-7h-1a9 9 0 0 1-9-9V15a9 9 0 0 1 9-9z" fill={paint.yellow} />
      <Path d="M18.5 17.5c0-3.4 2.5-5.5 5.6-5.5 3.2 0 5.5 2 5.5 4.9 0 4.1-5.4 4-5.4 8.1" stroke={paint.brown} strokeWidth={4} strokeLinecap="round" fill="none" />
      <Circle cx="24.2" cy="31" r="2.5" fill={paint.brown} />
    </>
  ),
  video: (
    <>
      <Rect x="4" y="9" width="40" height="27" rx="8" fill={paint.blue} />
      <Path d="M4 28h40a8 8 0 0 1-8 8H12a8 8 0 0 1-8-8z" fill={paint.blueDeep} />
      <Path d="M20 16.6v11.8c0 1.3 1.4 2 2.5 1.3l8.9-5.9c.9-.6.9-2 0-2.6l-8.9-5.9c-1.1-.7-2.5 0-2.5 1.3z" fill={paint.white} />
      <Rect x="15" y="39" width="18" height="4" rx="2" fill={paint.blueDeep} />
    </>
  ),
  bell: (
    <>
      <Circle cx="24" cy="39" r="5" fill={paint.orange} />
      <Circle cx="24" cy="8" r="4" fill={paint.yellowDeep} />
      <Path d="M24 8c-8.3 0-13 6-13 14v7l-4 5.5c-1 1.5 0 3.5 2 3.5h30c2 0 3-2 2-3.5L37 29v-7c0-8-4.7-14-13-14z" fill={paint.yellow} />
      <Path d="M7.5 33.8h33l.5.7c1 1.5 0 3.5-2 3.5H9c-2 0-3-2-2-3.5z" fill={paint.yellowDeep} />
      <Path d="M17 22c0-4 1.6-6.5 4.2-7.6" stroke={paint.white} strokeWidth={2.6} strokeLinecap="round" fill="none" opacity={0.8} />
    </>
  ),
  coin: (
    <>
      <Circle cx="24" cy="26" r="18" fill={paint.yellowDeep} />
      <Circle cx="24" cy="23" r="18" fill={paint.yellow} />
      <Circle cx="24" cy="23" r="13.5" fill="none" stroke={paint.yellowDeep} strokeWidth={2} />
      {/* 가운데 무늬는 출석 도장과 같은 오리발 */}
      <G transform="translate(14.4 13) scale(0.8)">
        <Path d="M12 21.5 3 6.5Q6.5 10 9.2 8.6L12 2.5l2.8 6.1Q17.5 10 21 6.5Z" fill={paint.orange} />
      </G>
    </>
  ),
  megaphone: (
    <>
      <Path d="M14 30l3.5 11a2.5 2.5 0 0 0 2.4 1.8h2.6a2.5 2.5 0 0 0 2.4-3.2L22 30z" fill={paint.brown} />
      <Path d="M36 8v30L20 31h-8a7 7 0 0 1-7-7v-2a7 7 0 0 1 7-7h8z" fill={paint.orange} />
      <Path d="M5 23h31v15l-16-7h-8a7 7 0 0 1-7-7z" fill={paint.orangeDeep} />
      <Rect x="33" y="5" width="6" height="36" rx="3" fill={paint.yellow} />
      <Path d="M42 18.5a6 6 0 0 1 0 9" stroke={paint.yellowDeep} strokeWidth={3} strokeLinecap="round" fill="none" />
    </>
  ),
  chat: (
    <>
      <Path d="M20 17h15a8 8 0 0 1 8 8v7a8 8 0 0 1-8 8v5l-7-5h-8z" fill={paint.blueSoft} />
      <Path d="M13 5h17a9 9 0 0 1 9 9v8a9 9 0 0 1-9 9H19l-8 6v-6.3A9 9 0 0 1 4 22v-8a9 9 0 0 1 9-9z" fill={paint.blue} />
      <Circle cx="14" cy="18" r="2.5" fill={paint.white} />
      <Circle cx="21.5" cy="18" r="2.5" fill={paint.white} />
      <Circle cx="29" cy="18" r="2.5" fill={paint.white} />
    </>
  ),
  shoe: (
    <>
      <Path d="M5 15c0-2 2.4-3 4-1.6 2.6 2.3 6 2 8-.9 1-1.5 3-1.8 4.2-.5l9.3 10.2 8.5 2.6A6 6 0 0 1 43 30.5V34H5z" fill={paint.green} />
      <Path d="M22 21l4-3.2M26 25l4-3.2" stroke={paint.white} strokeWidth={2.6} strokeLinecap="round" />
      <Path d="M5 32h38v2a5 5 0 0 1-5 5H10a5 5 0 0 1-5-5z" fill={paint.greenDeep} />
    </>
  ),
  food: (
    <>
      <Circle cx="13.5" cy="18" r="5" fill={paint.brown} />
      <Circle cx="34.5" cy="18" r="5" fill={paint.brown} />
      <Circle cx="29" cy="13" r="5.5" fill={paint.brownSoft} />
      <Circle cx="19" cy="13" r="5.5" fill={paint.brown} />
      <Circle cx="24" cy="18" r="6" fill={paint.brownSoft} />
      <Path d="M5 22h38c0 11-6.5 20-14 20H19C11.5 42 5 33 5 22z" fill={paint.blue} />
      <Path d="M8 32.5c2.5 5.7 6.5 9.5 11 9.5h10c4.5 0 8.5-3.8 11-9.5z" fill={paint.blueDeep} />
      <Rect x="3" y="19" width="42" height="6" rx="3" fill={paint.blueSoft} />
      <Ellipse cx="24" cy="34.5" rx="4" ry="3.2" fill={paint.white} />
      <Circle cx="18.8" cy="31" r="1.8" fill={paint.white} />
      <Circle cx="22.3" cy="28.9" r="1.8" fill={paint.white} />
      <Circle cx="25.7" cy="28.9" r="1.8" fill={paint.white} />
      <Circle cx="29.2" cy="31" r="1.8" fill={paint.white} />
    </>
  ),
  /** 더기: 노란 오리. 안내하는 마스코트라 한 화면에 하나만 쓴다 */
  deogi: (
    <>
      <Path d="M23 9c-2.5-1.5-3-4-1.5-5.5C22.5 5 24 5 25 3c2 1.5 1.8 4.5 0 6z" fill={paint.yellowDeep} />
      <Path d="M24 7c11 0 18 7.5 18 18.5C42 37 34.5 43 24 43S6 37 6 25.5C6 14.5 13 7 24 7z" fill={paint.yellow} />
      <Ellipse cx="12.5" cy="29" rx="3.6" ry="2.4" fill={paint.rose} />
      <Ellipse cx="35.5" cy="29" rx="3.6" ry="2.4" fill={paint.rose} />
      <Circle cx="15.5" cy="22" r="2.7" fill={paint.ink} />
      <Circle cx="32.5" cy="22" r="2.7" fill={paint.ink} />
      <Circle cx="16.4" cy="21.1" r="0.9" fill={paint.white} />
      <Circle cx="33.4" cy="21.1" r="0.9" fill={paint.white} />
      {/* 납작하고 넓은 부리: 병아리로 보이지 않게 한다 */}
      <Path d="M24 30c5 0 9 1 9 3.5S29 38 24 38s-9-2-9-4.5 4-3.5 9-3.5z" fill={paint.orangeDeep} />
      <Path d="M24 25c3 0 4 2 6 3.2 2 1.1 4.5 1.5 4.5 3.6 0 2.4-5 3.4-10.5 3.4s-10.5-1-10.5-3.4c0-2.1 2.5-2.5 4.5-3.6C20 27 21 25 24 25z" fill={paint.orange} />
      <Circle cx="21.8" cy="28.7" r="0.8" fill={paint.orangeDeep} />
      <Circle cx="26.2" cy="28.7" r="0.8" fill={paint.orangeDeep} />
    </>
  ),
} satisfies Record<string, ReactElement>;

export type ArtName = keyof typeof arts;

export interface ArtProps {
  name: ArtName;
  size: number;
  /** 화면 낭독기가 읽을 이름. 없으면 꾸밈으로 보고 읽지 않는다 */
  label?: string;
}

/** 색이 있는 그림 (선물, 달력, 더기…). 선 아이콘은 Icon, 펫은 PetArt */
export function Art({ name, size, label }: ArtProps) {
  return (
    <View
      accessible={!!label}
      accessibilityRole={label ? 'image' : undefined}
      accessibilityLabel={label}
      importantForAccessibility={label ? 'yes' : 'no-hide-descendants'}
      style={{ width: size, height: size }}
    >
      <Svg width={size} height={size} viewBox="0 0 48 48" accessible={false}>
        {arts[name]}
      </Svg>
    </View>
  );
}
