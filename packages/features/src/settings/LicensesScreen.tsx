import { ScrollView, View } from 'react-native';
import { licensesFor, licenseSummary } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { colors, FlowScaffold, space, Text, stroke } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';

/** 오픈소스 라이선스. Flutter 는 showLicensePage 를 썼다 */
export function LicensesScreen() {
  const nav = useNavigator();
  const { channel } = usePlatform();
  const list = licensesFor(channel);
  const kinds = [...new Set(list.map((l) => l.license))];
  return (
    <FlowScaffold title="오픈소스 라이선스" onLeading={() => nav.back()}>
      <ScrollView contentContainerStyle={{ paddingBottom: space.s32 }}>
        <Text color="sub" leading="normal" keepAll style={{ paddingHorizontal: space.s20, paddingTop: space.s12, paddingBottom: space.s8 }}>
          덕분에는 아래 오픈소스를 써서 만들었어요.
        </Text>
        {list.map((l) => (
          <View key={l.name} style={{ paddingHorizontal: space.s20, paddingVertical: space.s14, borderBottomWidth: stroke.line, borderBottomColor: colors.line }}>
            <Text size="body" weight="semibold">
              {l.name}
            </Text>
            <Text size="caption" color="sub" style={{ marginTop: space.s2 }}>
              {`${l.license} · ${l.url}`}
            </Text>
          </View>
        ))}
        {kinds.map((k) => (
          <Text key={k} size="caption" color="sub" leading="normal" keepAll style={{ paddingHorizontal: space.s20, marginTop: space.s16 }}>
            {licenseSummary[k]}
          </Text>
        ))}
      </ScrollView>
    </FlowScaffold>
  );
}
