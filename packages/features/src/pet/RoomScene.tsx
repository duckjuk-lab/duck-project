import Svg, { Circle, Ellipse, G, Path, Rect } from 'react-native-svg';
import { colors } from '@dukbune/ui';

/** 그림 좌표. 화면 폭에 맞춰 가운데를 기준으로 잘라 채운다 */
const viewBox = '0 0 360 300';

/** 방 배경: 벽 · 창문 · 액자 · 화분 · 바닥 · 러그. 펫은 이 위에 따로 올린다. 꾸미기(2차)가 생기면 물건을 나눠 받는다 */
export function RoomScene() {
  return (
    <Svg width="100%" height="100%" viewBox={viewBox} preserveAspectRatio="xMidYMax slice" accessible={false}>
      <Rect width="360" height="300" fill={colors.primarySoft} />
      {/* 창문 */}
      <G transform="translate(-5 -14)">
        <Rect x="34" y="78" width="84" height="92" rx="14" fill={colors.surface} />
        <Rect x="42" y="86" width="68" height="76" rx="8" fill={colors.tileSky} />
        <Circle cx="92" cy="106" r="9" fill={colors.tileYellow} />
        <Path d="M42 146c12-12 24-12 34-2 10-12 24-12 34-2v12a8 8 0 0 1-8 8H50a8 8 0 0 1-8-8z" fill={colors.tileMint} />
        <Path d="M76 86v76M42 124h68" stroke={colors.surface} strokeWidth={5} />
        <Rect x="28" y="168" width="96" height="9" rx="4.5" fill={colors.surface} />
      </G>
      {/* 액자 */}
      <Rect x="262" y="88" width="56" height="50" rx="10" fill={colors.surface} />
      <G transform="translate(277 100) scale(1.1)">
        <Path d="M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7.2a4.3 4.3 0 0 1 7.5 2.6C19.5 15.4 12 20 12 20z" fill={colors.roomRug} />
      </G>
      {/* 바닥 */}
      <Rect y="214" width="360" height="86" fill={colors.roomFloor} />
      <Rect y="208" width="360" height="8" fill={colors.surface} />
      <Path d="M0 244h360M0 274h360" stroke={colors.roomFloorEdge} strokeWidth={1.5} opacity={0.5} />
      {/* 화분 */}
      <Path d="M300 196c-16-4-22-18-20-32 14 2 22 12 22 26 0-18 8-30 22-34 4 18-4 34-20 40z" fill={colors.roomPlant} />
      <Path d="M284 194h36l-4 30a5 5 0 0 1-5 4h-18a5 5 0 0 1-5-4z" fill={colors.roomRug} />
      <Rect x="281" y="190" width="42" height="9" rx="4.5" fill={colors.roomRug} />
      {/* 러그 */}
      <Ellipse cx="180" cy="262" rx="112" ry="24" fill={colors.roomRug} opacity={0.75} />
      <Ellipse cx="180" cy="262" rx="90" ry="17" fill={colors.primarySoft} opacity={0.7} />
    </Svg>
  );
}
