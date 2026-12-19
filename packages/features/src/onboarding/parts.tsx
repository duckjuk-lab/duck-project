import { View } from 'react-native';
import { colors, HeaderIconButton, radius, size, space, Text, useHostNavigation } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';

export const onboardingSteps = 3;
const stepBarHeight = 4;

/**
 * 온보딩 단계 머리: 뒤로 + 단계 막대 + "N / 3" 한 줄. 온보딩은 건너뛸 수 없고 뒤로는 이전 단계로만 간다.
 * 토스처럼 앱을 띄운 곳이 뒤로가기를 그리면 자체 뒤로 버튼은 숨긴다 (토스 검수).
 */
export function StepHeader({ step }: { step: number }) {
  const nav = useNavigator();
  const hostHasBack = useHostNavigation();
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center', height: size.header, paddingHorizontal: space.s20 }}>
      {hostHasBack ? null : (
        <View style={{ marginLeft: -space.s12, marginRight: space.s4 }}>
          <HeaderIconButton icon="back" label="뒤로" onPress={() => nav.back()} />
        </View>
      )}
      <View style={{ flex: 1, flexDirection: 'row', gap: space.s4 }}>
        {Array.from({ length: onboardingSteps }, (_, i) => (
          <View key={i} style={{ flex: 1, height: stepBarHeight, borderRadius: radius.pill, backgroundColor: i < step ? colors.primary : colors.line }} />
        ))}
      </View>
      <Text size="label" weight="semibold" color="sub" compact style={{ marginLeft: space.s12 }} accessibilityLabel={`${onboardingSteps}단계 중 ${step}단계`}>
        {`${step} / ${onboardingSteps}`}
      </Text>
    </View>
  );
}

/** 온보딩 제목 + 설명 */
export function OnboardingTitle({ title, description }: { title: string; description?: string }) {
  return (
    <View>
      <Text size="headline" weight="bold" leading="tight" accessibilityRole="header">
        {title}
      </Text>
      {description ? (
        <Text size="body" color="sub" leading="normal" keepAll style={{ marginTop: space.s10 }}>
          {description}
        </Text>
      ) : null}
    </View>
  );
}
