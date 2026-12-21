import type { ReactNode } from 'react';
import { ScrollView, View, type StyleProp, type ViewStyle } from 'react-native';
import { Badge } from './boxes';
import { SmallPrimaryButton } from './buttons';
import { EmojiCircle, type EmojiName } from './Emoji';
import { Icon } from './Icon';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, radius, size, space, stroke, type ColorName, type FontSize, type Weight } from './tokens';

const emptyCircle = 96;
const emptyEmojiSize = 60;

/** 제목 + 보조 글씨 두 줄 */
export function TitleSub({
  title,
  sub,
  titleSize = 'bodyLarge',
  titleWeight = 'bold',
  subSize = 'caption',
  titleColor = 'ink',
  gap = 2,
}: {
  title: string;
  sub: string;
  titleSize?: FontSize;
  titleWeight?: Weight;
  subSize?: FontSize;
  titleColor?: ColorName;
  gap?: number;
}) {
  return (
    <View style={{ flexShrink: 1 }}>
      <Text size={titleSize} weight={titleWeight} color={titleColor} keepAll>
        {title}
      </Text>
      <View style={{ height: gap }} />
      <Text size={subSize} color="sub" keepAll>
        {sub}
      </Text>
    </View>
  );
}

/** 아래 구분선이 있는 목록 행 */
export function DividedRow({ children, onPress, showDivider = true, paddingVertical = space.s14, accessibilityLabel }: { children: ReactNode; onPress?: () => void; showDivider?: boolean; paddingVertical?: number; accessibilityLabel?: string }) {
  const style = { paddingVertical, borderBottomWidth: showDivider ? stroke.line : 0, borderBottomColor: colors.line };
  // 누를 수 없는 줄은 버튼으로 감싸지 않는다. 웹은 꺼진 <button> 안의 버튼(줄 끝 '열기' 등)도 눌리지 않는다
  if (!onPress) {
    return (
      <View style={style} accessible={!!accessibilityLabel} accessibilityLabel={accessibilityLabel}>
        {children}
      </View>
    );
  }
  return (
    <Tap
      onPress={onPress}
      accessibilityLabel={accessibilityLabel}
      style={style}
    >
      {children}
    </Tap>
  );
}

/** 섹션 제목. 갈 곳이 있으면 오른쪽 화살표, 아직 못 쓰는 기능이면 '준비 중' 배지 */
export function SectionHeader({ title, onPress }: { title: string; onPress?: () => void }) {
  const text = (
    <Text size="title2" weight="heavy" keepAll accessibilityRole="header" style={{ flexShrink: 1 }}>
      {title}
    </Text>
  );
  if (!onPress) {
    return (
      <View style={{ flexDirection: 'row', alignItems: 'center', gap: space.s8 }}>
        {text}
        <View style={{ alignSelf: 'center' }}>
          <Badge label="준비 중" />
        </View>
      </View>
    );
  }
  return (
    <Tap onPress={onPress} accessibilityLabel={title} hitSlop={space.s10} style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
      {text}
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
    : { backgroundColor: colors.bg };
}

/** 흰 카드. 화면의 모든 묶음은 이 모양 하나만 쓴다 */
export function Card({ children, tone = 'surface', style, testID }: { children: ReactNode; tone?: ColorName; style?: StyleProp<ViewStyle>; testID?: string }) {
  return (
    <View testID={testID} style={[{ backgroundColor: colors[tone], borderRadius: radius.cardLg, padding: space.cardPad }, style]}>
      {children}
    </View>
  );
}

export interface ChipItem<T extends string> {
  id: T;
  label: string;
}

/** 가로로 넘기는 고르기 칩 (전체/적립/사용, 상품 종류). Flutter: ChoiceChipRow */
export function ChipTabs<T extends string>({ items, value, onChange, paddingHorizontal = space.s20 }: { items: readonly ChipItem<T>[]; value: T; onChange: (id: T) => void; paddingHorizontal?: number }) {
  return (
    <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ flexGrow: 0 }} contentContainerStyle={{ flexDirection: 'row', gap: space.s8, paddingHorizontal }} accessibilityRole="tablist">
      {items.map((it) => {
        const on = it.id === value;
        return (
          <Tap
            key={it.id}
            onPress={() => onChange(it.id)}
            selected={on}
            accessibilityRole="tab"
            accessibilityLabel={it.label}
            // 보이는 높이는 36, 누르는 영역은 48
            style={{ minHeight: size.iconButton, minWidth: size.iconButton, alignItems: 'center', justifyContent: 'center' }}
          >
            <View
              style={{
                minHeight: size.chip,
                paddingHorizontal: space.s14,
                borderRadius: radius.pill,
                alignItems: 'center',
                justifyContent: 'center',
                backgroundColor: on ? colors.ink : colors.surface,
                borderWidth: stroke.line,
                borderColor: on ? colors.ink : colors.border,
              }}
            >
              <Text size="label" weight="bold" color={on ? 'onFill' : 'ink'}>
                {it.label}
              </Text>
            </View>
          </Tap>
        );
      })}
    </ScrollView>
  );
}

/** 목록이 비었을 때 */
export function EmptyState({ emoji, title, message, actionLabel, onAction, actionTestID }: { emoji: EmojiName; title: string; message?: string; actionLabel?: string; onAction?: () => void; actionTestID?: string }) {
  return (
    <View style={{ alignItems: 'center', paddingVertical: space.s48, paddingHorizontal: space.s32 }}>
      <EmojiCircle name={emoji} color="bg" circleSize={emptyCircle} emojiSize={emptyEmojiSize} />
      <Text size="title5" weight="heavy" align="center" keepAll style={{ marginTop: space.s20 }}>
        {title}
      </Text>
      {message ? (
        <Text color="sub" align="center" leading="normal" keepAll style={{ marginTop: space.s6 }}>
          {message}
        </Text>
      ) : null}
      {actionLabel && onAction ? (
        <View style={{ marginTop: space.s20 }}>
          <SmallPrimaryButton label={actionLabel} onPress={onAction} testID={actionTestID} height={size.buttonSm} borderRadius={radius.button} fontSize="body" paddingHorizontal={space.s20} />
        </View>
      ) : null}
    </View>
  );
}
