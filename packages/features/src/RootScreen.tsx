import { ActivityIndicator, View } from 'react-native';
import { colors, PrimaryCta, space, Text } from '@dukbune/ui';
import { useOnboarded } from './app/server';
import { MainTabs } from './app/tabs';
import { BenefitScreen } from './benefit/BenefitScreen';
import { HomeScreen } from './home/HomeScreen';
import { MyScreen } from './my/MyScreen';
import { PetScreen } from './pet/PetScreen';
import { TermsScreen } from './onboarding/TermsScreen';

/** 처음 화면 ('/'): 필수 약관 동의가 서버에 있으면 탭(홈·혜택·펫·MY), 없으면 온보딩 첫 단계(약관) */
export function RootScreen() {
  const onboarded = useOnboarded();
  if (onboarded.isPending) {
    return (
      <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: colors.surface }}>
        <ActivityIndicator color={colors.primary} accessibilityLabel="불러오는 중" />
      </View>
    );
  }
  if (onboarded.isError) {
    return (
      <View style={{ flex: 1, justifyContent: 'center', padding: space.s20, backgroundColor: colors.surface }}>
        <Text size="title4" weight="heavy" align="center">
          잠시 연결이 안 돼요
        </Text>
        <View style={{ height: space.s24 }} />
        <PrimaryCta label="다시 시도" onPress={() => void onboarded.refetch()} />
      </View>
    );
  }
  return onboarded.data ? <MainTabs screens={tabScreens} /> : <TermsScreen />;
}

const tabScreens = {
  home: () => <HomeScreen />,
  benefit: () => <BenefitScreen />,
  pet: () => <PetScreen />,
  my: () => <MyScreen />,
}
