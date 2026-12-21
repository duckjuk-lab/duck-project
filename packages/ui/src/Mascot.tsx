import { View } from 'react-native';
import { Emoji } from './Emoji';
import { Text } from './Text';
import { colors, radius, size, space } from './tokens';

const avatarArtSize = 28;

/** 더기(오리) 원 */
export function MascotAvatar() {
  return (
    <View style={{ width: size.avatar, height: size.avatar, borderRadius: radius.pill, backgroundColor: colors.mascotTint, alignItems: 'center', justifyContent: 'center' }}>
      <Emoji name="baby-chick" size={avatarArtSize} label="더기" />
    </View>
  );
}

/** 더기 + 말풍선 */
export function MascotBubble({ message, bubbleColor = 'surface' }: { message: string; bubbleColor?: 'surface' | 'bg' }) {
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center', flexShrink: 1, flexGrow: 1 }}>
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
