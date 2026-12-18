import { View } from 'react-native';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, radius, size, space, type FontSize } from './tokens';

export interface PrimaryCtaProps {
  label: string;
  /** 없으면 꺼진 버튼 */
  onPress?: (() => void) | null;
  caption?: string;
  fontSize?: FontSize;
  testID?: string;
}

/** 화면 아래 고정 주 버튼 (한 화면에 하나) */
export function PrimaryCta({ label, onPress, caption, fontSize = 'title4', testID }: PrimaryCtaProps) {
  const enabled = !!onPress;
  return (
    <Tap
      onPress={onPress}
      scaleOnPress
      testID={testID}
      accessibilityLabel={label}
      style={{
        height: size.ctaHeight,
        borderRadius: radius.cta,
        backgroundColor: enabled ? colors.primary : colors.bg,
        paddingHorizontal: space.s12,
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      <Text size={fontSize} weight="heavy" color={enabled ? 'onPrimary' : 'sub'} numberOfLines={1} adjustsFontSizeToFit>
        {label}
      </Text>
      {caption ? (
        <Text size="caption2" weight="bold" color="onPrimarySub">
          {caption}
        </Text>
      ) : null}
    </Tap>
  );
}

/** 주 버튼 아래 회색 글씨 버튼 */
export function SubtleButton({ label, onPress }: { label: string; onPress: () => void }) {
  return (
    <Tap onPress={onPress} accessibilityLabel={label} style={{ height: size.buttonMd, borderRadius: radius.buttonSm, alignItems: 'center', justifyContent: 'center' }}>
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
      style={{ height: size.buttonHeight, borderRadius: radius.tile, backgroundColor: colors.bg, alignItems: 'center', justifyContent: 'center' }}
    >
      <Text size="subtitle" weight="bold">
        {label}
      </Text>
    </Tap>
  );
}

/** 작은 주 버튼 (출석하기, 받기, 교환하기). muted: 지금 못 하는 일 */
export function SmallPrimaryButton({ label, onPress, muted, height = 36 }: { label: string; onPress: () => void; muted?: boolean; height?: number }) {
  return (
    <Tap
      onPress={onPress}
      accessibilityLabel={label}
      // 보이는 높이는 36 이지만 누르는 영역은 48
      hitSlop={(size.iconButton - height) / 2}
      style={{ height, borderRadius: radius.chip, backgroundColor: muted ? colors.bg : colors.primary, paddingHorizontal: space.s14, justifyContent: 'center' }}
    >
      {/* 흰 글자가 밝은 브랜드색에서도 '큰 글자'로 판정되도록 굵게 */}
      <Text size="label" weight="bold" color={muted ? 'sub' : 'onPrimary'}>
        {label}
      </Text>
    </Tap>
  );
}

/** 버튼 두 개 사이처럼 단순한 세로 간격 */
export function Gap({ h = 0, w = 0 }: { h?: number; w?: number }) {
  return <View style={{ height: h, width: w }} />;
}
