import { Image, View } from 'react-native';
import { emojiData } from './emojiData';
import { colors, radius, type ColorName } from './tokens';

/** 그림으로 쓰는 Fluent Emoji (어느 휴대폰에서나 같은 모양). Flutter: core/design/app_emoji.dart */
export type EmojiName = keyof typeof emojiData;

/** label 이 없으면 꾸밈으로 보고 읽지 않는다 */
export function Emoji({ name, size, label }: { name: EmojiName; size: number; label?: string }) {
  return (
    <Image
      source={{ uri: emojiData[name] }}
      style={{ width: size, height: size }}
      resizeMode="contain"
      accessible={!!label}
      accessibilityRole={label ? 'image' : undefined}
      accessibilityLabel={label}
      aria-hidden={label ? undefined : true}
      importantForAccessibility={label ? 'yes' : 'no-hide-descendants'}
    />
  );
}

/** 둥근 사각형 안에 그림 */
export function EmojiTile({ name, color, tileSize = 40, emojiSize = 24, tileRadius = radius.tileSm }: { name: EmojiName; color: ColorName; tileSize?: number; emojiSize?: number; tileRadius?: number }) {
  return (
    <View style={{ width: tileSize, height: tileSize, borderRadius: tileRadius, backgroundColor: colors[color], alignItems: 'center', justifyContent: 'center', overflow: 'hidden' }}>
      <Emoji name={name} size={emojiSize} />
    </View>
  );
}

/** 원 안에 그림 */
export function EmojiCircle({ name, color, circleSize, emojiSize, label }: { name: EmojiName; color: ColorName; circleSize: number; emojiSize: number; label?: string }) {
  return (
    <View style={{ width: circleSize, height: circleSize, borderRadius: radius.pill, backgroundColor: colors[color], alignItems: 'center', justifyContent: 'center' }}>
      <Emoji name={name} size={emojiSize} label={label} />
    </View>
  );
}
