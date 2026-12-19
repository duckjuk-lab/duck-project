import { useRef, type ReactNode } from 'react';
import { Animated, Pressable, StyleSheet, View, type AccessibilityRole, type StyleProp, type ViewStyle } from 'react-native';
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

/**
 * 바깥(누르는 영역)이 가져가야 하는 배치 속성. 안쪽에 두면 줄(row) 안에서 flex: 1 같은 값이 먹지 않는다
 * (Pressable 이 내용 크기로 줄어든다). 나머지(배경·여백·정렬)는 눌림 효과가 함께 걸리도록 안쪽에 둔다.
 */
const outerKeys = new Set<string>([
  'flex', 'flexGrow', 'flexShrink', 'flexBasis', 'alignSelf', 'width', 'height', 'minWidth', 'maxWidth', 'minHeight', 'maxHeight', 'aspectRatio',
  'margin', 'marginTop', 'marginBottom', 'marginLeft', 'marginRight', 'marginHorizontal', 'marginVertical', 'marginStart', 'marginEnd',
  'position', 'top', 'bottom', 'left', 'right', 'start', 'end', 'zIndex',
]);

export function splitTapStyle(style: StyleProp<ViewStyle>): { outer: ViewStyle; inner: ViewStyle } {
  const flat = (StyleSheet.flatten(style) ?? {}) as Record<string, unknown>;
  const outer: Record<string, unknown> = {};
  const inner: Record<string, unknown> = { flexGrow: 1 };
  for (const [k, v] of Object.entries(flat)) (outerKeys.has(k) ? outer : inner)[k] = v;
  return { outer: outer as ViewStyle, inner: inner as ViewStyle };
}

/** 누를 수 있는 영역. Flutter Pressable / PlainTap. onPress 가 없으면 꺼진 상태로 읽힌다 */
export function Tap({ onPress, children, style, scaleOnPress, accessibilityLabel, accessibilityRole = 'button', selected, checked, expanded, testID, hitSlop }: TapProps) {
  const scale = useRef(new Animated.Value(1)).current;
  const to = (value: number) => Animated.timing(scale, { toValue: value, duration: duration.press, useNativeDriver: true }).start();
  const disabled = !onPress;
  const { outer, inner } = splitTapStyle(style);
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
      style={outer}
    >
      {({ pressed }) => (
        <Animated.View style={[inner, scaleOnPress ? { transform: [{ scale }] } : pressed ? { opacity: 0.85 } : null]}>{children}</Animated.View>
      )}
    </Pressable>
  );
}

/** 누를 수 있으면 버튼, 아니면 한 번에 읽는 줄. 누를 게 없는 줄을 '꺼진 버튼'으로 읽지 않게 한다 */
export function TapOrView({ onPress, accessibilityLabel, style, testID, children }: { onPress?: (() => void) | null; accessibilityLabel: string; style?: StyleProp<ViewStyle>; testID?: string; children: ReactNode }) {
  if (!onPress) {
    return (
      <View accessible accessibilityLabel={accessibilityLabel} style={style} testID={testID}>
        {children}
      </View>
    );
  }
  return (
    <Tap onPress={onPress} accessibilityLabel={accessibilityLabel} style={style} testID={testID}>
      {children}
    </Tap>
  );
}
