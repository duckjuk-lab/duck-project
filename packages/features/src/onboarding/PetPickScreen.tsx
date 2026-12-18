import { View } from 'react-native';
import { expectedDailyFood, petGrowFood, petSpecies } from '@dukbune/core';
import { CheckBadge, Emoji, FlowScaffold, isEmojiName, PrimaryCta, radius, selectedStyle, space, Tap, Text } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { OnboardingTitle, StepHeader } from './parts';
import { useOnboarding } from './store';

const faceEmojiSize = 85;
/** 처음부터 다 키울 때까지 걸리는 날 (매일 미션을 다 하는 기준) */
const daysToGrow = Math.ceil(petGrowFood / expectedDailyFood);

/** 함께 키울 펫 고르기 (2/3). 고른 펫은 첫 먹이 화면에서 서버에 남긴다 */
export function PetPickScreen() {
  const nav = useNavigator();
  const { species, selectSpecies } = useOnboarding();
  return (
    <FlowScaffold header={<StepHeader step={2} />} bottom={<PrimaryCta label="다음" testID="pet-pick-next" onPress={() => nav.push(routes.firstFeed)} />}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s32 }}>
        <OnboardingTitle title={'덕분에에서 함께 키울\n친구를 골라주세요'} description={`매일 오면 ${daysToGrow}일쯤 다 자라요`} />
        <View style={{ flexDirection: 'row', gap: space.s10, marginTop: space.s32 }}>
          {petSpecies.map((s) => {
            const on = s.id === species;
            return (
              <View key={s.id} style={{ flex: 1 }}>
                <Tap
                  onPress={() => selectSpecies(s.id)}
                  accessibilityRole="radio"
                  accessibilityLabel={s.label}
                  selected={on}
                  style={[{ borderRadius: radius.card, paddingTop: space.s18, paddingBottom: space.s14, alignItems: 'center' }, selectedStyle(on)]}
                >
                  {isEmojiName(s.face) ? <Emoji name={s.face} size={faceEmojiSize} /> : null}
                  <Text size="bodyLarge" weight="heavy" style={{ marginTop: space.s6 }}>
                    {s.label}
                  </Text>
                </Tap>
                {on ? (
                  <View style={{ position: 'absolute', right: space.s10, top: -8 }} pointerEvents="none">
                    <CheckBadge />
                  </View>
                ) : null}
              </View>
            );
          })}
        </View>
      </View>
    </FlowScaffold>
  );
}
