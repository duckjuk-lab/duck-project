import type { ReactNode } from 'react';
import { View } from 'react-native';
import { Emoji, type EmojiName } from './Emoji';
import { Icon } from './Icon';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, radius, size, space, stroke, type ColorName, type FontSize, type Weight } from './tokens';

/** 제목 + 보조 글씨 두 줄 */
export function TitleSub({
  title,
  sub,
  titleSize = 'bodyLarge',
  titleWeight = 'bold',
  subSize = 'caption',
  gap = 2,
}: {
  title: string;
  sub: string;
  titleSize?: FontSize;
  titleWeight?: Weight;
  subSize?: FontSize;
  gap?: number;
}) {
  return (
    <View style={{ flexShrink: 1 }}>
      <Text size={titleSize} weight={titleWeight}>
        {title}
      </Text>
      <View style={{ height: gap }} />
      <Text size={subSize} color="sub">
        {sub}
      </Text>
    </View>
  );
}

/** 아래 구분선이 있는 목록 행 */
export function DividedRow({ children, onPress, showDivider = true, accessibilityLabel }: { children: ReactNode; onPress?: () => void; showDivider?: boolean; accessibilityLabel?: string }) {
  return (
    <Tap
      onPress={onPress}
      accessibilityLabel={accessibilityLabel}
      style={{ paddingVertical: space.s14, borderBottomWidth: showDivider ? 1 : 0, borderBottomColor: colors.line }}
    >
      {children}
    </Tap>
  );
}

/** 둥근 사각형 안에 이모지 */
export function EmojiTile({ emoji, color, tileSize = size.tileSm, emojiSize = 28, tileRadius = radius.tileSm }: { emoji: EmojiName; color: ColorName; tileSize?: number; emojiSize?: number; tileRadius?: number }) {
  return (
    <View style={{ width: tileSize, height: tileSize, borderRadius: tileRadius, backgroundColor: colors[color], alignItems: 'center', justifyContent: 'center', overflow: 'hidden' }}>
      <Emoji name={emoji} size={emojiSize} />
    </View>
  );
}

/** 섹션 제목 + 오른쪽 화살표 */
export function SectionHeader({ title, onPress }: { title: string; onPress: () => void }) {
  return (
    <Tap onPress={onPress} accessibilityLabel={title} style={{ flexDirection: 'row', alignItems: 'center' }}>
      <Text size="title2" weight="heavy" style={{ flex: 1 }}>
        {title}
      </Text>
      <Icon name="chevronRight" />
    </Tap>
  );
}

/** 둥근 네모 체크박스 (24, r7) */
export function SquareCheck({ checked }: { checked: boolean }) {
  return (
    <View
      style={{
        width: size.check,
        height: size.check,
        borderRadius: radius.checkbox,
        alignItems: 'center',
        justifyContent: 'center',
        backgroundColor: checked ? colors.primary : colors.surface,
        borderWidth: checked ? 0 : stroke.checkbox,
        borderColor: colors.checkboxBorder,
      }}
    >
      {checked ? <Icon name="check" size="xs" color="onPrimary" strokeWidth="heavy" /> : null}
    </View>
  );
}

/** 고른 표시 원 (선택 카드 오른쪽 위) */
export function CheckBadge() {
  return (
    <View style={{ width: size.check, height: size.check, borderRadius: radius.pill, backgroundColor: colors.primary, alignItems: 'center', justifyContent: 'center' }}>
      <Icon name="check" size="xs" color="onPrimary" strokeWidth="heavy" />
    </View>
  );
}

/** 고른 항목 표시 (연한 배경 + 2px 테두리) */
export function selectedStyle(selected: boolean) {
  return selected
    ? { backgroundColor: colors.primaryTint, borderWidth: stroke.selected, borderColor: colors.primary }
    : { backgroundColor: colors.bg, borderWidth: stroke.selected, borderColor: 'transparent' };
}
