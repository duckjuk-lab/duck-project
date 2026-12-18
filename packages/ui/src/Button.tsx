import React from 'react';
import { Pressable, StyleSheet, Text } from 'react-native';
import { colors, radius, size } from './tokens';

export interface ButtonProps {
  label: string;
  onPress: () => void;
  disabled?: boolean;
}

/** 주 버튼 (브랜드색 채움) */
export function Button({ label, onPress, disabled }: ButtonProps) {
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityState={{ disabled }}
      disabled={disabled}
      onPress={onPress}
      style={({ pressed }) => [styles.button, pressed && styles.pressed, disabled && styles.disabled]}
    >
      <Text style={styles.label}>{label}</Text>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  button: {
    height: size.buttonHeight,
    borderRadius: radius.button,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
  },
  pressed: { backgroundColor: colors.primaryStrong },
  disabled: { opacity: 0.4 },
  label: { color: colors.onPrimary, fontSize: 17, fontWeight: '700' },
});
