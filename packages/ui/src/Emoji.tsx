import { Text } from 'react-native';

/**
 * 시안의 임시 이모지. Flutter 는 Fluent Emoji PNG 를 썼다 (app/assets/emoji).
 * 미니앱 번들에 그림을 넣는 방법을 정하기 전까지는 기기 이모지 글자로 그린다.
 * 실제 캐릭터·상품 그림이 나오면 이 컴포넌트 안만 바꾼다.
 */
const emojis = {
  airplane: '✈️',
  'baby-chick': '🐤',
  'billed-cap': '🧢',
  bone: '🦴',
  'bowl-with-spoon': '🥣',
  'cat-face': '🐱',
  'convenience-store': '🏪',
  'cup-with-straw': '🥤',
  'cut-of-meat': '🥩',
  'dog-face': '🐶',
  dog: '🐕',
  duck: '🦆',
  'hot-beverage': '☕',
  'money-bag': '💰',
  'person-walking': '🚶',
  pill: '💊',
  'potted-plant': '🪴',
  'poultry-leg': '🍗',
  'red-question-mark': '❓',
  scarf: '🧣',
  shield: '🛡️',
  'shopping-bags': '🛍️',
  'spiral-calendar': '🗓️',
  't-shirt': '👕',
  'teddy-bear': '🧸',
  television: '📺',
  ticket: '🎫',
  window: '🪟',
  'wrapped-gift': '🎁',
  bell: '🔔',
  'speech-balloon': '💬',
  loudspeaker: '📢',
  'waving-hand': '👋',
  envelope: '✉️',
} as const;

export type EmojiName = keyof typeof emojis;

export function isEmojiName(name: string): name is EmojiName {
  return name in emojis;
}

export interface EmojiProps {
  name: EmojiName;
  size: number;
  /** 화면 낭독기가 읽을 이름. 없으면 꾸밈으로 보고 읽지 않는다 */
  label?: string;
}

/** 글자 이모지는 그림보다 조금 작게 보여서 줄 높이를 크기에 맞춘다 */
const glyphScale = 0.82;

export function Emoji({ name, size, label }: EmojiProps) {
  return (
    <Text
      accessible={!!label}
      accessibilityLabel={label}
      importantForAccessibility={label ? 'yes' : 'no-hide-descendants'}
      allowFontScaling={false}
      style={{ fontSize: Math.round(size * glyphScale), lineHeight: size, width: size, height: size, textAlign: 'center' }}
    >
      {emojis[name]}
    </Text>
  );
}
