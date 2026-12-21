import { useRef, type ReactNode } from 'react';
import { Animated, Easing, Pressable, StyleSheet, View, type AccessibilityRole, type StyleProp, type ViewStyle } from 'react-native';
import { duration } from './tokens';

export interface TapProps {
  onPress?: (() => void) | null;
  /** 길게 누르기와 손을 떼기 (먹이 연속으로 주기) */
  onLongPress?: () => void;
  onPressOut?: () => void;
  children?: ReactNode;
  style?: StyleProp<ViewStyle>;
  /** 누를 때 살짝 줄어든다 (주 버튼) */
  scaleOnPress?: boolean;
  /** 누르는 동안 회색 막을 깔지 않는다 (글자 링크, 그림 타일). Flutter PlainTap */
  plain?: boolean;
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
/** 누르는 동안 바탕과 내용 사이에 까는 막 (Flutter InkWell 의 기본 강조색) */
const pressedInk = '#BCBCBC66';
const easeOut = Easing.bezier(0, 0, 0.58, 1);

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
export function Tap({ onPress, onLongPress, onPressOut, children, style, scaleOnPress, plain, accessibilityLabel, accessibilityRole = 'button', selected, checked, expanded, testID, hitSlop }: TapProps) {
  const scale = useRef(new Animated.Value(1)).current;
  const ink = useRef(new Animated.Value(0)).current;
  const press = (down: boolean) => {
    if (scaleOnPress) Animated.timing(scale, { toValue: down ? pressedScale : 1, duration: duration.press, easing: easeOut, useNativeDriver: true }).start();
    if (!plain) Animated.timing(ink, { toValue: down ? 1 : 0, duration: duration.fast, easing: Easing.linear, useNativeDriver: true }).start();
  };
  const disabled = !onPress;
  const { outer, inner } = splitTapStyle(style);
  return (
    <Pressable
      onPress={onPress ?? undefined}
      disabled={disabled}
      onPressIn={() => press(true)}
      onLongPress={onLongPress}
      onPressOut={() => {
        press(false);
        onPressOut?.();
      }}
      accessibilityRole={accessibilityRole}
      accessibilityLabel={accessibilityLabel}
      accessibilityState={{ disabled, selected, checked, expanded }}
      hitSlop={hitSlop}
      testID={testID}
      style={outer}
    >
      <Animated.View style={[inner, scaleOnPress ? { transform: [{ scale }] } : null]}>
        {plain || disabled ? null : <Animated.View pointerEvents="none" style={[StyleSheet.absoluteFill, { backgroundColor: pressedInk, borderRadius: inner.borderRadius, opacity: ink }]} />}
        {children}
      </Animated.View>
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
