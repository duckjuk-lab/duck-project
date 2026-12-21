import { View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Icon, type IconName } from './Icon';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, radius, space, stroke } from './tokens';

const floatingShadowY = 4;
const floatingShadowBlur = 12;

type TabItem<T extends string> = { id: T; label: string; icon: IconName };

/**
 * 하단 탭바. Flutter: app/shell.dart
 * floating: 토스 미니앱용. 토스 가이드는 "토스가 주는 플로팅 형태" 만 요구하고 수치는 주지 않는다 →
 * 화면 가장자리에서 띄운 둥근 막대로 그리고, 샌드박스에서 토스 화면과 맞춰 본다.
 * 화면 흐름 안에 두므로(겹쳐 띄우지 않음) 내용이 탭바에 가려지지 않는다.
 */
export function TabBar<T extends string>({ tabs, value, onChange, floating = false }: { tabs: readonly TabItem<T>[]; value: T; onChange: (id: T) => void; floating?: boolean }) {
  const items = tabs.map((t) => {
    const on = t.id === value;
    return (
      <Tap key={t.id} onPress={() => onChange(t.id)} selected={on} accessibilityRole="tab" accessibilityLabel={t.label} testID={`tab-${t.id}`} style={{ flex: 1, alignItems: 'center' }}>
        <Icon name={t.icon} size="xl" color="tabInactive" filled={on} />
        <Text size="caption" weight="semibold" color="tabInactive" leading="normal" compact style={{ marginTop: space.s4 }}>
          {t.label}
        </Text>
      </Tap>
    );
  });
  if (floating) {
    return (
      <SafeAreaView edges={['bottom']} style={{ backgroundColor: colors.bg }} testID="tabbar-floating">
        <View style={{ paddingHorizontal: space.s16, paddingTop: space.s8, paddingBottom: space.s12 }}>
          <View
            accessibilityRole="tablist"
            style={{
              flexDirection: 'row',
              paddingVertical: space.s10,
              borderRadius: radius.pill,
              backgroundColor: colors.surface,
              borderWidth: stroke.line,
              borderColor: colors.line,
              shadowColor: colors.ink,
              shadowOpacity: 0.08,
              shadowRadius: floatingShadowBlur,
              shadowOffset: { width: 0, height: floatingShadowY },
              elevation: 4,
            }}
          >
            {items}
          </View>
        </View>
      </SafeAreaView>
    );
  }
  return (
    <SafeAreaView edges={['bottom']} style={{ backgroundColor: colors.surface, borderTopWidth: stroke.line, borderTopColor: colors.line }}>
      <View accessibilityRole="tablist" style={{ flexDirection: 'row', paddingTop: space.s10, paddingBottom: space.s12 }}>
        {items}
      </View>
    </SafeAreaView>
  );
}
