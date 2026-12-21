import { View } from 'react-native';
import { termsItems } from '@dukbune/core';
import { FlowScaffold, Text, colors, radius, space } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { SettingsRow } from '../my/parts';
import { useSample, useSampleStore } from '../sample/store';

/** 약관 전문은 볼 약관을 적어 두고 연다 */
export function useOpenTerms() {
  const nav = useNavigator();
  const store = useSampleStore();
  return (termsId: string) => {
    store.setState({ termsId });
    nav.push(routes.termsDetail);
  };
}

/** 약관 및 정책 목록. Flutter: TermsListScreen */
export function TermsListScreen() {
  const nav = useNavigator();
  const open = useOpenTerms();
  return (
    <FlowScaffold title="약관 및 정책" onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20 }}>
        {termsItems
          .filter((t) => t.hasDetail)
          .map((t) => (
            <SettingsRow key={t.id} title={t.label} onPress={() => open(t.id)} testID={`terms-${t.id}`} />
          ))}
      </View>
    </FlowScaffold>
  );
}

/** 약관 본문. 전문은 확정 후 넣는다. Flutter: TermsDetailScreen */
export function TermsDetailScreen() {
  const nav = useNavigator();
  const id = useSample((s) => s.termsId);
  const item = termsItems.find((t) => t.id === id) ?? termsItems.find((t) => t.hasDetail)!;
  return (
    <FlowScaffold title={item.label} onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s40 }}>
        <Text size="label" weight="bold" color={item.required ? 'primaryStrong' : 'sub'}>
          {item.required ? '필수 동의' : '선택 동의'}
        </Text>
        <View style={{ marginTop: space.s12, padding: space.cardPad, borderRadius: radius.tile, backgroundColor: colors.bg }}>
          <Text color="sub" leading="relaxed" keepAll>
            약관 전문이 확정되면 이 자리에 들어가요.
          </Text>
        </View>
      </View>
    </FlowScaffold>
  );
}
