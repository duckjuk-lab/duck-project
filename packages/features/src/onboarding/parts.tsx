import { View } from 'react-native';
import { HeaderIconButton, Text, colors, radius, space, useHostNavigation } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';

/** 1 반려동물 여부 · 2 펫 고르기 · 3 첫 먹이 */
export const onboardingSteps = 3;
const stepBarHeight = 4;

/** 온보딩 단계 머리: 뒤로 + "N / 3" + 단계 막대. 건너뛸 수 없고 뒤로는 이전 단계로만 간다. Flutter: StepHeader */
export function StepHeader({ step }: { step: number }) {
  const nav = useNavigator();
  const hostHasBack = useHostNavigation();
  return (
    <View style={{ paddingHorizontal: space.s8, paddingTop: space.s8 }}>
      <View style={{ flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
        {hostHasBack ? <View /> : <HeaderIconButton icon="back" label="뒤로" onPress={nav.back} />}
        <Text size="label" weight="bold" color="sub" compact style={{ marginRight: space.s12 }} accessibilityLabel={`${onboardingSteps}단계 중 ${step}단계`}>
          {`${step} / ${onboardingSteps}`}
        </Text>
      </View>
      <View style={{ flexDirection: 'row', gap: space.s4, paddingHorizontal: space.s12, paddingTop: space.s6 }}>
        {Array.from({ length: onboardingSteps }, (_, i) => (
          <View key={i} style={{ flex: 1, height: stepBarHeight, borderRadius: radius.pill, backgroundColor: i < step ? colors.primary : colors.line }} />
        ))}
      </View>
    </View>
  );
}

export function OnboardingTitle({ title, description }: { title: string; description?: string }) {
  return (
    <View>
      <Text size="headline1" weight="heavy" leading="tight" accessibilityRole="header">
        {title}
      </Text>
      {description ? (
        <Text size="bodyLarge" color="sub" leading="normal" keepAll style={{ marginTop: space.s10 }}>
          {description}
        </Text>
      ) : null}
    </View>
  );
}

/** 뒤로 가기가 없는 화면의 머리 자리 */
export const HeaderSpace = ({ height = 72 }: { height?: number }) => <View style={{ height }} />;
