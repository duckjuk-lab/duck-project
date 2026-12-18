import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Animated, Easing, View } from 'react-native';
import Svg, { Circle } from 'react-native-svg';
import { colors, radius, type ColorName } from './tokens';

const barDuration = 500;
const ringDuration = 600;
const clamp01 = (v: number) => Math.min(1, Math.max(0, v));

/** 둥근 진행 막대 */
export function ProgressBar({ value, height = 8, color = 'primary', trackColor = 'bg' }: { value: number; height?: number; color?: ColorName; trackColor?: ColorName }) {
  const v = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    Animated.timing(v, { toValue: clamp01(value), duration: barDuration, easing: Easing.out(Easing.cubic), useNativeDriver: false }).start();
  }, [v, value]);
  return (
    <View
      accessibilityRole="progressbar"
      accessibilityValue={{ min: 0, max: 100, now: Math.round(clamp01(value) * 100) }}
      style={{ height, borderRadius: radius.pill, backgroundColor: colors[trackColor], overflow: 'hidden' }}
    >
      <Animated.View
        style={{
          height,
          borderRadius: radius.pill,
          backgroundColor: colors[color],
          width: v.interpolate({ inputRange: [0, 1], outputRange: ['0%', '100%'] }),
        }}
      />
    </View>
  );
}

/** 원형 진행률 (오늘 간식) */
export function RingProgress({ value, children, size = 64, strokeWidth = 7 }: { value: number; children?: ReactNode; size?: number; strokeWidth?: number }) {
  const target = clamp01(value);
  const [shown, setShown] = useState(0);
  const anim = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    const id = anim.addListener(({ value: x }) => setShown(x));
    Animated.timing(anim, { toValue: target, duration: ringDuration, easing: Easing.out(Easing.cubic), useNativeDriver: false }).start();
    return () => anim.removeListener(id);
  }, [anim, target]);
  // 시안: r=26 (64 기준)
  const r = size / 2 - 6;
  const circumference = 2 * Math.PI * r;
  return (
    <View
      accessibilityRole="progressbar"
      accessibilityValue={{ min: 0, max: 100, now: Math.round(target * 100) }}
      style={{ width: size, height: size, alignItems: 'center', justifyContent: 'center' }}
    >
      <Svg width={size} height={size} style={{ position: 'absolute' }}>
        <Circle cx={size / 2} cy={size / 2} r={r} stroke={colors.bg} strokeWidth={strokeWidth} fill="none" />
        {shown > 0 ? (
          <Circle
            cx={size / 2}
            cy={size / 2}
            r={r}
            stroke={colors.primary}
            strokeWidth={strokeWidth}
            strokeLinecap="round"
            fill="none"
            strokeDasharray={`${circumference} ${circumference}`}
            strokeDashoffset={circumference * (1 - shown)}
            rotation={-90}
            origin={`${size / 2}, ${size / 2}`}
          />
        ) : null}
      </Svg>
      {children}
    </View>
  );
}
