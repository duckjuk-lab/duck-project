import { View } from 'react-native';
import { guardians } from '@dukbune/core';
import { FlowScaffold, Icon, PrimaryCta, Tap, Text, radius, selectedStyle, size, space } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { OnboardingTitle, StepHeader } from './parts';
import { useOnboarding } from './store';

/** 반려동물 보호자인지 (1/3). Flutter: onboarding/presentation/guardian_screen.dart */
export function GuardianScreen() {
  const nav = useNavigator();
  const { guardian, selectGuardian } = useOnboarding();
  return (
    <FlowScaffold header={<StepHeader step={1} />} bottom={<PrimaryCta label="다음" testID="guardian-next" onPress={guardian ? () => nav.push(routes.petPick) : null} />}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s32 }}>
        <OnboardingTitle title={'지금 함께 사는\n반려동물이 있나요?'} description="알려주시면 맞춤 상품을 골라드려요" />
        <View style={{ marginTop: space.s32, gap: space.s10 }}>
          {guardians.map((g) => {
            const on = g.id === guardian;
            return (
              <Tap
                key={g.id}
                onPress={() => selectGuardian(g.id)}
                accessibilityRole="radio"
                accessibilityLabel={g.label}
                checked={on}
                style={[{ minHeight: size.listRow, borderRadius: radius.tile, paddingHorizontal: space.s20, flexDirection: 'row', alignItems: 'center' }, selectedStyle(on)]}
              >
                <Text size="subtitle" weight="bold" keepAll style={{ flex: 1 }}>
                  {g.label}
                </Text>
                {on ? <Icon name="check" size="md" color="primary" strokeWidth="bold" /> : null}
              </Tap>
            );
          })}
        </View>
      </View>
    </FlowScaffold>
  );
}
