import type { ReactNode } from 'react';
import { View } from 'react-native';
import Svg, { Path } from 'react-native-svg';
import { Emoji } from './Emoji';
import { Text } from './Text';
import { colors, radius } from './tokens';

const webStroke = 1.1;

/** 출석 도장으로 쓰는 오리발 (브랜드색 발 + 물갈퀴 선). Flutter: DuckFootStamp */
export function DuckFootStamp({ size = 26 }: { size?: number }) {
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24" accessible={false}>
      <Path fill={colors.primary} d="M12 21.5 3 6.5Q6.5 10 9.2 8.6L12 2.5l2.8 6.1Q17.5 10 21 6.5Z" />
      <Path d="M12 16 5.5 8M12 16V5M12 16l6.5-8" stroke={colors.onPrimary} strokeWidth={webStroke} fill="none" strokeLinecap="round" />
    </Svg>
  );
}

export type StampState = 'done' | 'upcoming' | 'gift';

/** 도장 한 줄(7일). 하루씩 일곱 번 넘기지 않게 한 번에 읽는다 */
export function StampRow({ done, total, children }: { done: number; total: number; children: ReactNode }) {
  return (
    <View accessible accessibilityLabel={`${total}일 중 ${done}일 출석했어요`} style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
      {children}
    </View>
  );
}

/** 출석 도장 원 (도장 / 남은 날 / 7일째 선물) */
export function AttendanceStamp({ state, label, size = 40 }: { state: StampState; label: string; size?: number }) {
  return (
    <View
      accessible
      accessibilityLabel={state === 'done' ? `${label} 출석했어요` : state === 'gift' ? `${label} 선물 상자` : `${label} 아직`}
      style={{
        width: size,
        height: size,
        borderRadius: radius.pill,
        alignItems: 'center',
        justifyContent: 'center',
        backgroundColor: state === 'done' ? colors.primaryTint : state === 'gift' ? colors.primary : colors.bg,
      }}
    >
      {state === 'done' ? <DuckFootStamp size={size * 0.68} /> : state === 'gift' ? <Emoji name="wrapped-gift" size={size * 0.64} /> : (
        <Text size="caption" weight="bold" color="sub" compact>
          {label}
        </Text>
      )}
    </View>
  );
}
