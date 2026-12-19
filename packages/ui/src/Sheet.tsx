import type { ReactNode } from 'react';
import { Modal, Pressable, View } from 'react-native';
import { colors, radius, space } from './tokens';

/** 아래에서 올라오는 시트. 바깥이나 뒤로 가기를 누르면 onClose */
export function Sheet({ visible, onClose, children }: { visible: boolean; onClose: () => void; children: ReactNode }) {
  return (
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onClose}>
      <Pressable style={{ flex: 1, backgroundColor: colors.scrim }} onPress={onClose} accessibilityRole="button" accessibilityLabel="닫기" />
      {/* 두 손가락으로 Z 를 그려도(VoiceOver 뒤로) 닫힌다 */}
      <View accessibilityViewIsModal onAccessibilityEscape={onClose} style={{ backgroundColor: colors.surface, borderTopLeftRadius: radius.cardLg, borderTopRightRadius: radius.cardLg, padding: space.s20, paddingBottom: space.s28 }}>
        {children}
      </View>
    </Modal>
  );
}
