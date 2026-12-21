import { useState, type ReactNode } from 'react';
import { View } from 'react-native';
import Svg, { Rect } from 'react-native-svg';
import { Text } from './Text';
import { colors, radius, size, space, type ColorName } from './tokens';

const bannerHeight = 50;
const badgeRadius = 7;

/** 점선 테두리 상자 (비어 있는 자리). Flutter: DashedBorderBox */
export function DashedBox({ children, borderRadius = radius.card, color = 'dashed' }: { children: ReactNode; borderRadius?: number; color?: ColorName }) {
  const [box, setBox] = useState({ w: 0, h: 0 });
  const w = 1.5;
  return (
    <View onLayout={(e) => setBox({ w: e.nativeEvent.layout.width, h: e.nativeEvent.layout.height })}>
      {box.w > 0 ? (
        <Svg width={box.w} height={box.h} style={{ position: 'absolute' }} accessible={false}>
          <Rect x={w / 2} y={w / 2} width={box.w - w} height={box.h - w} rx={borderRadius} fill="none" stroke={colors[color]} strokeWidth={w} strokeDasharray="5 4" />
        </Svg>
      ) : null}
      {children}
    </View>
  );
}

/** 배너 광고 자리 (높이 50) */
export function AdBannerSlot() {
  return (
    <View accessible accessibilityLabel="광고 자리" style={{ minHeight: bannerHeight, backgroundColor: colors.bg, alignItems: 'center', justifyContent: 'center' }}>
      <Text size="caption" color="sub">
        광고
      </Text>
    </View>
  );
}

/** 작은 표시 (광고, 제일 많이 줘요, 보유 중). Flutter: OfferBadge */
export function Badge({ label, color = 'sub', background = 'bg' }: { label: string; color?: ColorName; background?: ColorName }) {
  return (
    <View style={{ alignSelf: 'flex-start', backgroundColor: colors[background], borderRadius: badgeRadius, paddingHorizontal: space.s6, paddingVertical: space.s2 }}>
      <Text size="caption2" weight="bold" color={color}>
        {label}
      </Text>
    </View>
  );
}

/** 브랜드색 카드 위 작은 글자. 흰 글자만 얹으면 흐려서 진한 바탕을 깐다 */
export function OnPrimaryChip({ label }: { label: string }) {
  return (
    <View style={{ alignSelf: 'flex-start', maxWidth: '100%', backgroundColor: colors.primaryStrong, borderRadius: radius.chip, paddingHorizontal: space.s8, paddingVertical: space.s2 }}>
      <Text size="caption" weight="bold" color="onPrimary" keepAll>
        {label}
      </Text>
    </View>
  );
}

/** 원 안에 아무거나 */
export function Circle({ children, diameter = size.avatar, color = 'bg' }: { children?: ReactNode; diameter?: number; color?: ColorName }) {
  return <View style={{ width: diameter, height: diameter, borderRadius: radius.pill, backgroundColor: colors[color], alignItems: 'center', justifyContent: 'center' }}>{children}</View>;
}
