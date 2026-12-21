import { View } from 'react-native';
import { speciesInfo, type PetSpecies } from '@dukbune/core';
import { PetArt, Text, colors, radius, space } from '@dukbune/ui';
import { usePet } from '../app/server';
import { usePetNews, useToday } from '../app/today';

const faceSize = 32;

/** 펫이 먼저 거는 오늘의 한 줄 (홈·펫 탭). Flutter: pet/presentation/pet_news.dart */
export function PetNews() {
  const pet = usePet();
  const today = useToday();
  const line = usePetNews(today);
  const species = (pet.data?.species ?? 'dog') as PetSpecies;
  if (!line) return null;
  return (
    <View accessible accessibilityLabel={`${speciesInfo(species).petName}의 오늘 소식: ${line}`} style={{ flexDirection: 'row', alignItems: 'center' }}>
      <PetArt species={species} variant="face" size={faceSize} />
      <View
        style={{
          marginLeft: space.s8,
          flexShrink: 1,
          paddingHorizontal: space.s14,
          paddingVertical: space.s10,
          backgroundColor: colors.surface,
          borderRadius: radius.bubble,
          borderTopLeftRadius: radius.bubbleTail,
        }}
      >
        <Text weight="bold" keepAll>
          {line}
        </Text>
      </View>
    </View>
  );
}
