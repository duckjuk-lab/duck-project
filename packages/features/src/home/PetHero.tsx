import { View } from 'react-native';
import { formatNumber, type PetSpeciesInfo } from '@dukbune/core';
import { colors, PetArt, PrimaryCta, radius, space, Tap, Text } from '@dukbune/ui';

const petArtSize = 124;

/**
 * 홈의 주인공 카드: 펫 이름·기분 + 오늘의 한 줄 + 먹이 주기.
 * 누르면 펫 방으로 가는 윗부분과 먹이 버튼을 나란히 둔다 (버튼 안에 버튼을 넣지 않는다).
 */
export function PetHero({ info, mood, mealStatus, news, food, onOpen, onFeed }: { info: PetSpeciesInfo; mood: string; mealStatus: string; news: string | null; food: number; onOpen: () => void; onFeed: () => void }) {
  return (
    <View style={{ backgroundColor: colors.primarySoft, borderRadius: radius.cardLg, padding: space.cardPad }}>
      <Tap onPress={onOpen} testID="home-pet" accessibilityLabel={`${info.petName} 방으로, ${mood}, ${mealStatus}${news ? `, 오늘 소식: ${news}` : ''}`}>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <View style={{ flex: 1 }}>
            <Text size="label" weight="semibold" color="primaryStrong">
              {info.petName}
            </Text>
            <Text size="headline" weight="bold" style={{ marginTop: space.s2 }} accessibilityLiveRegion="polite">
              {mood}
            </Text>
            <Text size="label" color="sub" keepAll style={{ marginTop: space.s4 }}>
              {mealStatus}
            </Text>
            {news ? (
              <View style={{ alignSelf: 'flex-start', marginTop: space.s14, paddingHorizontal: space.s12, paddingVertical: space.s8, backgroundColor: colors.surface, borderRadius: radius.bubble, borderTopRightRadius: radius.bubbleTail }}>
                <Text size="label" weight="semibold" leading="normal" keepAll testID="pet-news">
                  {news}
                </Text>
              </View>
            ) : null}
          </View>
          <View style={{ marginLeft: space.s8 }}>
            <PetArt species={info.id} size={petArtSize} label={info.petName} />
          </View>
        </View>
      </Tap>
      <View style={{ marginTop: space.s16 }}>
        <PrimaryCta inCard label={`먹이 주기 · ${formatNumber(food)}개`} accessibilityLabel={`먹이 주기, 먹이 ${formatNumber(food)}개 있어요`} onPress={onFeed} testID="home-feed" />
      </View>
    </View>
  );
}
