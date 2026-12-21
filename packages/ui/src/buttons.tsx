import { View } from 'react-native';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, radius, size, space, type ColorName, type FontSize, type Weight } from './tokens';

export interface PrimaryCtaProps {
  label: string;
  /** 없으면 꺼진 버튼 */
  onPress?: (() => void) | null;
  caption?: string;
  fontSize?: FontSize;
  /** 카드 안에 둘 때 (높이 48) */
  inCard?: boolean;
  /** 보이는 글자와 다르게 읽어야 할 때 */
  accessibilityLabel?: string;
  testID?: string;
}

/** 화면 아래 고정 주 버튼 (한 화면에 하나) */
export function PrimaryCta({ label, onPress, caption, inCard = false, fontSize = inCard ? 'bodyLarge' : 'title4', accessibilityLabel = label, testID }: PrimaryCtaProps) {
  const enabled = !!onPress;
  return (
    <Tap
      onPress={onPress}
      scaleOnPress
      testID={testID}
      accessibilityLabel={accessibilityLabel}
      style={{
        minHeight: inCard ? size.buttonMd : size.ctaHeight,
        borderRadius: inCard ? radius.button : radius.cta,
        backgroundColor: enabled ? colors.primary : colors.bg,
        paddingHorizontal: space.s12,
        paddingVertical: space.s8,
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <Text size={fontSize} weight="heavy" color={enabled ? 'onPrimary' : 'sub'} align="center" keepAll>
        {label}
      </Text>
      {caption ? (
        <Text size="caption2" weight="bold" color={enabled ? 'onPrimarySub' : 'sub'}>
          {caption}
        </Text>
      ) : null}
    </Tap>
  );
}

/** 주 버튼 아래 회색 글씨 버튼 */
export function SubtleButton({ label, onPress, testID }: { label: string; onPress: () => void; testID?: string }) {
  return (
    <Tap onPress={onPress} testID={testID} accessibilityLabel={label} style={{ minHeight: size.buttonMd, borderRadius: radius.buttonSm, alignItems: 'center', justifyContent: 'center' }}>
      <Text size="bodyLarge" weight="bold" color="sub">
        {label}
      </Text>
    </Tap>
  );
}

/** 넓은 회색 버튼 (더보기) */
export function GrayWideButton({ label, onPress, accessibilityLabel }: { label: string; onPress: () => void; accessibilityLabel?: string }) {
  return (
    <Tap
      onPress={onPress}
      accessibilityLabel={accessibilityLabel ?? label}
      style={{ minHeight: size.buttonHeight, paddingVertical: space.s8, borderRadius: radius.cta, backgroundColor: colors.bg, alignItems: 'center', justifyContent: 'center' }}
    >
      <Text size="subtitle" weight="bold">
        {label}
      </Text>
    </Tap>
  );
}

export interface SmallPrimaryButtonProps {
  label: string;
  onPress?: (() => void) | null;
  /** 지금 못 하는 일 (누르면 왜 못 하는지 알려 준다) */
  muted?: boolean;
  height?: number;
  borderRadius?: number;
  fontSize?: FontSize;
  paddingHorizontal?: number;
  accessibilityLabel?: string;
  testID?: string;
}

/** 작은 주 버튼 (출석하기, 받기, 교환하기) */
export function SmallPrimaryButton({ label, onPress, muted, height = 36, borderRadius = radius.chip, fontSize = 'label', paddingHorizontal = space.s14, accessibilityLabel = label, testID }: SmallPrimaryButtonProps) {
  const off = muted || !onPress;
  return (
    <Tap
      onPress={onPress}
      accessibilityLabel={accessibilityLabel}
      testID={testID}
      // 보이는 높이는 36 이지만 자리와 누르는 영역은 48
      style={{ minHeight: size.iconButton, justifyContent: 'center' }}
    >
      <View style={{ minHeight: height, paddingVertical: space.s4, borderRadius, backgroundColor: off ? colors.bg : colors.primary, paddingHorizontal, alignItems: 'center', justifyContent: 'center' }}>
        {/* 흰 글자가 밝은 브랜드색에서도 '큰 글자'로 판정되도록 굵게 */}
        <Text size={fontSize} weight="bold" color={off ? 'sub' : 'onPrimary'}>
          {label}
        </Text>
      </View>
    </Tap>
  );
}

/** 밑줄 있는 글자 버튼 (나중에 할게요, 확률 보기). 보이는 글자는 작아도 세로 48 을 차지한다 */
export function TextLink({ label, onPress, size: textSize = 'label', color = 'sub', weight, accessibilityLabel = label, testID }: { label: string; onPress: () => void; accessibilityLabel?: string; size?: FontSize; color?: ColorName; weight?: Weight; testID?: string }) {
  return (
    <Tap plain onPress={onPress} accessibilityLabel={accessibilityLabel} testID={testID} style={{ minWidth: size.iconButton, minHeight: size.iconButton, alignSelf: 'center', alignItems: 'center', justifyContent: 'center' }}>
      <Text size={textSize} color={color} weight={weight} style={{ textDecorationLine: 'underline' }}>
        {label}
      </Text>
    </Tap>
  );
}

/** 버튼 두 개 사이처럼 단순한 세로 간격 */
export function Gap({ h = 0, w = 0 }: { h?: number; w?: number }) {
  return <View style={{ height: h, width: w }} />;
}
