import { useState, type ReactNode } from 'react';
import { View } from 'react-native';
import { Icon, TapOrView, Text, Tap, colors, space, stroke, type ColorName } from '@dukbune/ui';

/** 설정 목록 한 줄: 제목 · (값) · 화살표. Flutter: SettingsRow */
export function SettingsRow({ title, value, onPress, testID }: { title: string; value?: string; onPress?: () => void; testID?: string }) {
  return (
    <TapOrView onPress={onPress} testID={testID} accessibilityLabel={value ? `${title}, ${value}` : title} style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s16 }}>
      <Text size="subtitle" keepAll style={{ flex: 1 }}>
        {title}
      </Text>
      {value ? (
        <Text size="label" color="sub">
          {value}
        </Text>
      ) : null}
      {onPress ? (
        <View style={{ marginLeft: space.s4 }}>
          <Icon name="chevronRight" size="sm" color="chevron" />
        </View>
      ) : null}
    </TapOrView>
  );
}

export function GroupTitle({ children }: { children: string }) {
  return (
    <Text size="label" weight="bold" color="sub" accessibilityRole="header" style={{ paddingTop: space.s24, paddingBottom: space.s4 }}>
      {children}
    </Text>
  );
}

/** 눌러서 펼치는 항목 (공지·자주 묻는 질문). above: 제목 위 작은 글, below: 제목 아래 날짜 */
export function Expandable({ title, above, below, aboveColor = 'primaryStrong', children, testID }: { title: string; above?: string; below?: string; aboveColor?: ColorName; children: ReactNode; testID?: string }) {
  const [open, setOpen] = useState(false);
  return (
    <View style={{ borderBottomWidth: stroke.line, borderBottomColor: colors.line }}>
      <Tap onPress={() => setOpen((o) => !o)} testID={testID} accessibilityLabel={[above, title, below].filter(Boolean).join(', ')} expanded={open} style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s16 }}>
        <View style={{ flex: 1 }}>
          {above ? (
            <Text size="caption" weight="bold" color={aboveColor} style={{ marginBottom: space.s2 }}>
              {above}
            </Text>
          ) : null}
          <Text size="subtitle" weight="semibold" keepAll>
            {title}
          </Text>
          {below ? (
            <Text size="caption" color="sub" style={{ marginTop: space.s4 }}>
              {below}
            </Text>
          ) : null}
        </View>
        <View style={{ transform: [{ rotate: open ? '90deg' : '0deg' }] }}>
          <Icon name="chevronRight" size="sm" color="chevron" />
        </View>
      </Tap>
      {open ? <View style={{ paddingBottom: space.s18 }}>{children}</View> : null}
    </View>
  );
}
