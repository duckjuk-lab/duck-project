import { useRef, type ReactNode } from 'react';
import { Animated, Pressable, type AccessibilityRole, type StyleProp, type ViewStyle } from 'react-native';
import { duration } from './tokens';

export interface TapProps {
  onPress?: (() => void) | null;
  children?: ReactNode;
  style?: StyleProp<ViewStyle>;
  /** 누를 때 살짝 줄어든다 (주 버튼) */
  scaleOnPress?: boolean;
  accessibilityLabel?: string;
  accessibilityRole?: AccessibilityRole;
  selected?: boolean;
  /** 체크박스·펼치기 상태 */
  checked?: boolean;
  expanded?: boolean;
  testID?: string;
  /** 보이는 크기는 그대로 두고 누를 수 있는 영역을 넓힌다 (최소 48) */
  hitSlop?: number;
}

const pressedScale = 0.97;

/** 누를 수 있는 영역. Flutter Pressable / PlainTap. onPress 가 없으면 꺼진 상태로 읽힌다 */
export function Tap({ onPress, children, style, scaleOnPress, accessibilityLabel, accessibilityRole = 'button', selected, checked, expanded, testID, hitSlop }: TapProps) {
  const scale = useRef(new Animated.Value(1)).current;
  const to = (value: number) => Animated.timing(scale, { toValue: value, duration: duration.press, useNativeDriver: true }).start();
  const disabled = !onPress;
  return (
    <Pressable
      onPress={onPress ?? undefined}
      disabled={disabled}
      onPressIn={scaleOnPress ? () => to(pressedScale) : undefined}
      onPressOut={scaleOnPress ? () => to(1) : undefined}
      accessibilityRole={accessibilityRole}
      accessibilityLabel={accessibilityLabel}
      accessibilityState={{ disabled, selected, checked, expanded }}
      hitSlop={hitSlop}
      testID={testID}
    >
      {({ pressed }) => (
        <Animated.View style={[style, scaleOnPress ? { transform: [{ scale }] } : pressed ? { opacity: 0.85 } : null]}>{children}</Animated.View>
      )}
    </Pressable>
  );
}
