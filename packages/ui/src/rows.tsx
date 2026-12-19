import type { ReactNode } from 'react';
import { View, type StyleProp, type ViewStyle } from 'react-native';
import { Art, type ArtName } from './Art';
import { Icon } from './Icon';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, radius, size, space, stroke, type ColorName, type FontSize, type Weight } from './tokens';

/** 제목 + 보조 글씨 두 줄 */
export function TitleSub({
  title,
  sub,
  titleSize = 'body',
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
  const style = { paddingVertical: space.s14, borderBottomWidth: showDivider ? 1 : 0, borderBottomColor: colors.line };
  // 누를 수 없는 줄은 버튼으로 감싸지 않는다. 웹은 꺼진 <button> 안의 버튼(줄 끝 '열기' 등)도 눌리지 않는다
  if (!onPress) return <View style={style}>{children}</View>;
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

/** 둥근 사각형 안에 그림 */
export function ArtTile({ art, color, tileSize = size.tileSm, artSize = 28, tileRadius = radius.tileSm }: { art: ArtName; color: ColorName; tileSize?: number; artSize?: number; tileRadius?: number }) {
  return (
    <View style={{ width: tileSize, height: tileSize, borderRadius: tileRadius, backgroundColor: colors[color], alignItems: 'center', justifyContent: 'center', overflow: 'hidden' }}>
      <Art name={art} size={artSize} />
    </View>
  );
}

/** 섹션 제목 + 오른쪽 화살표 */
export function SectionHeader({ title, onPress }: { title: string; onPress: () => void }) {
  return (
    <Tap onPress={onPress} accessibilityLabel={title} style={{ flexDirection: 'row', alignItems: 'center' }}>
      <Text size="title" weight="heavy" style={{ flex: 1 }}>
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

/** 그림 타일 + 제목·부제 + 오른쪽(기본 화살표) 한 줄. 홈·혜택 목록 */
export function MissionRow({
  art,
  tile,
  title,
  sub,
  onPress,
  trailing,
  showDivider = true,
  testID,
}: {
  art: ArtName;
  tile: ColorName;
  title: string;
  sub: string;
  onPress?: () => void;
  trailing?: ReactNode;
  showDivider?: boolean;
  testID?: string;
}) {
  return (
    <DividedRow onPress={onPress} showDivider={showDivider} accessibilityLabel={`${title}, ${sub}`}>
      <View style={{ flexDirection: 'row', alignItems: 'center' }} testID={testID}>
        <ArtTile art={art} color={tile} />
        <View style={{ flex: 1, marginLeft: space.s14 }}>
          <TitleSub title={title} sub={sub} />
        </View>
        {trailing ?? (onPress ? <Icon name="chevronRight" size="sm" color="chevron" /> : null)}
      </View>
    </DividedRow>
  );
}

/** 흰 카드. 화면의 모든 묶음은 이 모양 하나만 쓴다 */
export function Card({ children, tone = 'surface', style, testID }: { children: ReactNode; tone?: ColorName; style?: StyleProp<ViewStyle>; testID?: string }) {
  return (
    <View testID={testID} style={[{ backgroundColor: colors[tone], borderRadius: radius.cardLg, padding: space.cardPad }, style]}>
      {children}
    </View>
  );
}

/** 할 일 한 줄: 둥근 체크 + 이름 + 받는 것 + 화살표. 줄 전체를 눌러 바로 하러 간다 */
export function TaskRow({ title, done, trailing, accessibilityLabel, onPress, testID }: { title: string; done: boolean; trailing?: ReactNode; accessibilityLabel: string; onPress?: () => void; testID?: string }) {
  const row = (
    <View style={{ minHeight: size.iconButton, flexDirection: 'row', alignItems: 'center' }}>
      <View
        style={{
          width: size.check,
          height: size.check,
          borderRadius: radius.pill,
          alignItems: 'center',
          justifyContent: 'center',
          backgroundColor: done ? colors.primary : colors.surface,
          borderWidth: done ? 0 : stroke.selected,
          borderColor: colors.border,
        }}
      >
        {done ? <Icon name="check" size="xs" color="onPrimary" strokeWidth="heavy" /> : null}
      </View>
      <Text weight="semibold" color={done ? 'sub' : 'ink'} style={{ marginLeft: space.s12, flex: 1 }}>
        {title}
      </Text>
      {trailing}
      {onPress ? <Icon name="chevronRight" size="sm" color="chevron" /> : null}
    </View>
  );
  if (!onPress) {
    return (
      <View accessible accessibilityLabel={accessibilityLabel} testID={testID}>
        {row}
      </View>
    );
  }
  return (
    <Tap onPress={onPress} accessibilityLabel={accessibilityLabel} testID={testID}>
      {row}
    </Tap>
  );
}

/** 가로로 늘어선 고르기 칩 (전체/적립/사용, 알림함 탭) */
export function ChipTabs<T extends string>({ items, value, onChange }: { items: readonly { id: T; label: string }[]; value: T; onChange: (id: T) => void }) {
  return (
    <View style={{ flexDirection: 'row', gap: space.s8, flexWrap: 'wrap' }} accessibilityRole="tablist">
      {items.map((it) => {
        const on = it.id === value;
        return (
          <Tap
            key={it.id}
            onPress={() => onChange(it.id)}
            selected={on}
            accessibilityRole="tab"
            accessibilityLabel={it.label}
            style={{ height: size.chip, paddingHorizontal: space.s14, borderRadius: radius.pill, justifyContent: 'center', backgroundColor: on ? colors.ink : colors.bg }}
          >
            <Text size="label" weight="bold" color={on ? 'onFill' : 'sub'}>
              {it.label}
            </Text>
          </Tap>
        );
      })}
    </View>
  );
}

/** 목록이 비었을 때 */
export function EmptyState({ art, title, message, action }: { art: ArtName; title: string; message?: string; action?: ReactNode }) {
  return (
    <View style={{ alignItems: 'center', paddingVertical: space.s48, paddingHorizontal: space.s20 }}>
      <Art name={art} size={64} />
      <Text size="subtitle" weight="heavy" align="center" style={{ marginTop: space.s16 }}>
        {title}
      </Text>
      {message ? (
        <Text color="sub" align="center" leading="normal" keepAll style={{ marginTop: space.s8 }}>
          {message}
        </Text>
      ) : null}
      {action ? <View style={{ marginTop: space.s20, alignSelf: 'stretch' }}>{action}</View> : null}
    </View>
  );
}
