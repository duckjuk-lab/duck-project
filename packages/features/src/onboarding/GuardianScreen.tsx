import { TextInput, View } from 'react-native';
import { guardians } from '@dukbune/core';
import { colors, fontSize, FlowScaffold, Icon, PrimaryCta, radius, selectedStyle, size, space, Tap, Text } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { OnboardingTitle, StepHeader } from './parts';
import { useOnboarding } from './store';

const realPetNameMax = 20;

/** 지금 함께 사는 반려동물 (1/3). 있으면 이름도 받는다 (선택, 기획서 3-1) */
export function GuardianScreen() {
  const nav = useNavigator();
  const { guardian, realPetName, selectGuardian, setRealPetName } = useOnboarding();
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
                selected={on}
                style={[{ minHeight: size.listRow, paddingVertical: space.s12, borderRadius: radius.tile, paddingHorizontal: space.s20, flexDirection: 'row', alignItems: 'center' }, selectedStyle(on)]}
              >
                <Text size="subtitle" weight="bold" keepAll style={{ flex: 1 }}>
                  {g.label}
                </Text>
                {on ? <Icon name="check" size="md" color="primary" strokeWidth="bold" /> : null}
              </Tap>
            );
          })}
        </View>
        {guardian && guardian !== 'none' ? (
          <View style={{ marginTop: space.s24 }}>
            <Text weight="bold">우리 아이 이름 (선택)</Text>
            <TextInput
              value={realPetName}
              onChangeText={setRealPetName}
              maxLength={realPetNameMax}
              placeholder="이름을 알려 주시면 그 아이 이야기로 골라 드려요"
              placeholderTextColor={colors.sub}
              accessibilityLabel="우리 아이 이름"
              style={{
                marginTop: space.s8,
                backgroundColor: colors.bg,
                borderRadius: radius.cardSm,
                paddingHorizontal: space.s16,
                minHeight: size.buttonHeight,
                fontSize: fontSize.body,
                color: colors.ink,
              }}
            />
          </View>
        ) : null}
      </View>
    </FlowScaffold>
  );
}
