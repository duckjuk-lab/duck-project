import { View } from 'react-native';
import type { PetSpecies } from '@dukbune/core';
import { Art } from './Art';
import { PetArt } from './PetArt';
import { Text } from './Text';
import { colors, radius, size, space } from './tokens';

const avatarArtSize = 28;

/** 더기(오리) 원 */
export function MascotAvatar() {
  return (
    <View style={{ width: size.avatar, height: size.avatar, borderRadius: radius.pill, backgroundColor: colors.mascotTint, alignItems: 'center', justifyContent: 'center' }}>
      <Art name="deogi" size={avatarArtSize} label="더기" />
    </View>
  );
}

/** 더기 + 말풍선 */
export function MascotBubble({ message, bubbleColor = 'surface' }: { message: string; bubbleColor?: 'surface' | 'bg' }) {
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center', flexShrink: 1 }}>
      <MascotAvatar />
      <View
        style={{
          marginLeft: space.s10,
          flexShrink: 1,
          paddingHorizontal: space.s14,
          paddingVertical: space.s10,
          backgroundColor: colors[bubbleColor],
          borderTopLeftRadius: radius.bubble,
          borderTopRightRadius: radius.bubble,
          borderBottomRightRadius: radius.bubble,
          borderBottomLeftRadius: radius.bubbleTail,
        }}
      >
        <Text weight="semibold" leading="normal" keepAll>
          {message}
        </Text>
      </View>
    </View>
  );
}

const petNewsFaceSize = 32;

/** 펫의 오늘 소식: 펫 얼굴 + 말풍선 (더기 안내와 달리 펫이 감정을 말한다) */
export function PetNewsBubble({ species, line, petName }: { species: PetSpecies; line: string; petName: string }) {
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center' }} accessible accessibilityLabel={`${petName}의 오늘 소식: ${line}`}>
      <PetArt species={species} variant="face" size={petNewsFaceSize} />
      <View
        style={{
          marginLeft: space.s8,
          flexShrink: 1,
          paddingHorizontal: space.s14,
          paddingVertical: space.s10,
          backgroundColor: colors.surface,
          borderTopLeftRadius: radius.bubbleTail,
          borderTopRightRadius: radius.bubble,
          borderBottomRightRadius: radius.bubble,
          borderBottomLeftRadius: radius.bubble,
        }}
      >
        <Text weight="bold" leading="normal" keepAll testID="pet-news">
          {line}
        </Text>
      </View>
    </View>
  );
}
