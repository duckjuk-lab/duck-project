import { Text as RNText, type TextProps as RNTextProps, type TextStyle } from 'react-native';
import { keepAll as keepAllText } from '@dukbune/core';
import { colors, fontSize, leading as leadings, weight as weights, type ColorName, type FontSize, type Leading, type Weight } from './tokens';

export interface TextProps extends RNTextProps {
  size?: FontSize;
  weight?: Weight;
  color?: ColorName;
  leading?: Leading;
  align?: TextStyle['textAlign'];
  /** 한국어를 낱말 단위로 줄바꿈한다 (문자열 children 만) */
  keepAll?: boolean;
}

/** 글자. Flutter AppText.of 와 같다: 자간 -0.02em, 줄 높이는 배수 */
export function Text({ size = 'body', weight = 'regular', color = 'ink', leading, align, keepAll, style, children, accessibilityLabel, ...rest }: TextProps) {
  const px = fontSize[size];
  const text = keepAll && typeof children === 'string' ? keepAllText(children) : children;
  return (
    <RNText
      {...rest}
      accessibilityLabel={accessibilityLabel ?? (keepAll && typeof children === 'string' ? children : undefined)}
      style={[
        {
          fontSize: px,
          fontWeight: weights[weight],
          color: colors[color],
          letterSpacing: px * -0.02,
          lineHeight: leading ? Math.round(px * leadings[leading]) : undefined,
          textAlign: align,
        },
        style,
      ]}
    >
      {text}
    </RNText>
  );
}
