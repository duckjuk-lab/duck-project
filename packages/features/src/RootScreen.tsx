import { View } from 'react-native';
import { usePlatform } from '@dukbune/platform';
import { colors } from '@dukbune/ui';
import { loadOf, LoadView } from './app/load';
import { useOnboarded } from './app/server';
import { MainTabs } from './app/tabs';
import { BenefitScreen } from './benefit/BenefitScreen';
import { HomeScreen } from './home/HomeScreen';
import { MyScreen } from './my/MyScreen';
import { PetScreen } from './pet/PetScreen';
import { LoginScreen } from './onboarding/LoginScreen';
import { TermsScreen } from './onboarding/TermsScreen';

/** 처음 화면 ('/'): 필수 약관 동의가 서버에 있으면 탭(홈·혜택·펫·MY), 없으면 온보딩 첫 단계 (토스는 약관, 독립 앱은 로그인) */
export function RootScreen() {
  const onboarded = useOnboarded();
  const { capabilities } = usePlatform();
  const load = loadOf(onboarded);
  if (load.state !== 'ready') {
    return (
      <View style={{ flex: 1, backgroundColor: colors.surface }}>
        <LoadView load={load} />
      </View>
    );
  }
  return onboarded.data ? <MainTabs screens={tabScreens} /> : capabilities.signInMethods.includes('toss') ? <TermsScreen /> : <LoginScreen />;
}

const tabScreens = {
  home: () => <HomeScreen />,
  benefit: () => <BenefitScreen />,
  pet: () => <PetScreen />,
  my: () => <MyScreen />,
}
