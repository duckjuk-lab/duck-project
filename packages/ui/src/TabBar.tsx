import { View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Icon, type IconName } from './Icon';
import { Tap } from './Tap';
import { Text } from './Text';
import { colors, space } from './tokens';

/** 하단 탭바. Flutter: app/shell.dart */
export function TabBar<T extends string>({ tabs, value, onChange }: { tabs: readonly { id: T; label: string; icon: IconName }[]; value: T; onChange: (id: T) => void }) {
  return (
    <SafeAreaView edges={['bottom']} style={{ backgroundColor: colors.surface, borderTopWidth: 1, borderTopColor: colors.line }}>
    <View accessibilityRole="tablist" style={{ flexDirection: 'row', paddingTop: space.s10, paddingBottom: space.s12 }}>
      {tabs.map((t) => {
        const on = t.id === value;
        return (
          <Tap key={t.id} onPress={() => onChange(t.id)} selected={on} accessibilityRole="tab" accessibilityLabel={t.label} testID={`tab-${t.id}`} style={{ flex: 1, alignItems: 'center' }}>
            <Icon name={t.icon} size="xl" color="tabInactive" filled={on} />
            <Text size="caption" weight="semibold" color="tabInactive" style={{ marginTop: space.s4 }}>
              {t.label}
            </Text>
          </Tap>
        );
      })}
    </View>
    </SafeAreaView>
  );
}
