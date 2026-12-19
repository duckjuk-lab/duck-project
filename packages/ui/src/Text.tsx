import { Text as RNText, type TextProps as RNTextProps, type TextStyle } from 'react-native';
import { keepAll as keepAllText } from '@dukbune/core';
import { colors, fontSize, leading as leadings, weight as weights, maxFontScale, type ColorName, type FontSize, type Leading, type Weight } from './tokens';

export interface TextProps extends RNTextProps {
  size?: FontSize;
  weight?: Weight;
  color?: ColorName;
  leading?: Leading;
  align?: TextStyle['textAlign'];
  /** 자리가 정해진 곳(탭·머리·도장): 휴대폰 글자 크기를 키워도 1.35배까지만 커진다 */
  compact?: boolean;
  /** 한국어를 낱말 단위로 줄바꿈한다 (문자열 children 만) */
  keepAll?: boolean;
}

/** 글자. Flutter AppText.of 와 같다: 자간 -0.02em, 줄 높이는 배수 */
export function Text({ size = 'body', weight = 'regular', color = 'ink', leading, align, keepAll, compact, style, children, accessibilityLabel, ...rest }: TextProps) {
  const px = fontSize[size];
  const text = keepAll && typeof children === 'string' ? keepAllText(children) : children;
  return (
    <RNText
      maxFontSizeMultiplier={compact ? maxFontScale.compact : px >= fontSize.headline ? maxFontScale.headline : undefined}
      {...rest}
      accessibilityLabel={accessibilityLabel ?? (text !== children ? (children as string) : undefined)}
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
