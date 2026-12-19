import { useState, type ReactNode } from 'react';
import { View } from 'react-native';
import { Art, colors, Icon, space, Tap, TapOrView, Text, type ArtName } from '@dukbune/ui';

/** 설정·MY 메뉴 한 줄: 제목 · (값) · 화살표. art 를 주면 카드 안에 두는 줄(그림 + 좌우 여백 없음)이 된다 */
export function MenuRow({ art, title, value, onPress, danger, testID }: { art?: ArtName; title: string; value?: string; onPress?: () => void; danger?: boolean; testID?: string }) {
  return (
    <TapOrView
      onPress={onPress}
      testID={testID}
      accessibilityLabel={value ? `${title}, ${value}` : title}
      style={{ flexDirection: 'row', alignItems: 'center', paddingHorizontal: art ? 0 : space.s20, minHeight: 56 }}
    >
      {art ? (
        <View style={{ marginRight: space.s12 }}>
          <Art name={art} size={28} />
        </View>
      ) : null}
      <Text size="body" weight="semibold" color={danger ? 'sub' : 'ink'} style={{ flex: 1 }}>
        {title}
      </Text>
      {value ? (
        <Text size="label" color="sub" style={{ marginRight: space.s6 }}>
          {value}
        </Text>
      ) : null}
      {onPress ? <Icon name="chevronRight" size="sm" color="chevron" /> : null}
    </TapOrView>
  );
}

export function GroupTitle({ children }: { children: string }) {
  return (
    <Text size="label" weight="bold" color="sub" accessibilityRole="header" style={{ paddingHorizontal: space.s20, paddingTop: space.s24, paddingBottom: space.s8 }}>
      {children}
    </Text>
  );
}

export function GroupGap() {
  return <View style={{ height: space.s8, backgroundColor: colors.bg, marginTop: space.s12 }} />;
}

/** 눌러서 펼치는 항목 (공지·자주 묻는 질문·약관) */
export function Expandable({ title, meta, children, testID }: { title: string; meta?: string; children: ReactNode; testID?: string }) {
  const [open, setOpen] = useState(false);
  return (
    <View style={{ borderBottomWidth: 1, borderBottomColor: colors.line }}>
      <Tap
        onPress={() => setOpen((o) => !o)}
        testID={testID}
        accessibilityLabel={meta ? `${title}, ${meta.replace(' · ', ', ')}` : title}
        expanded={open}
        style={{ flexDirection: 'row', alignItems: 'center', paddingHorizontal: space.s20, paddingVertical: space.s16 }}
      >
        <View style={{ flex: 1 }}>
          {meta ? (
            <Text size="caption" weight="bold" color="sub" style={{ marginBottom: space.s4 }}>
              {meta}
            </Text>
          ) : null}
          <Text size="body" weight="bold">
            {title}
          </Text>
        </View>
        <View style={{ transform: [{ rotate: open ? '-90deg' : '90deg' }] }}>
          <Icon name="chevronRight" size="sm" color="chevron" />
        </View>
      </Tap>
      {open ? <View style={{ paddingHorizontal: space.s20, paddingBottom: space.s20 }}>{children}</View> : null}
    </View>
  );
}
