import type { ReactNode } from 'react';
import { Modal, Pressable, ScrollView, View } from 'react-native';
import { PrimaryCta, SubtleButton } from './buttons';
import { Text } from './Text';
import { colors, radius, space } from './tokens';

/** 아래에서 올라오는 시트. 바깥이나 뒤로 가기를 누르면 onClose */
export function Sheet({ visible, onClose, children }: { visible: boolean; onClose: () => void; children: ReactNode }) {
  return (
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onClose}>
      <Pressable style={{ flex: 1, minHeight: space.s48, backgroundColor: colors.scrim }} onPress={onClose} accessibilityRole="button" accessibilityLabel="닫기" />
      <View style={{ backgroundColor: colors.scrim, flexShrink: 1 }}>
        {/* 두 손가락으로 Z 를 그려도(VoiceOver 뒤로) 닫힌다 */}
        <View
          accessibilityViewIsModal
          onAccessibilityEscape={onClose}
          style={{ flexShrink: 1, backgroundColor: colors.surface, borderTopLeftRadius: radius.cardLg, borderTopRightRadius: radius.cardLg, paddingHorizontal: space.s20, paddingTop: space.s12, paddingBottom: space.s16 }}
        >
          <View style={{ width: space.s40, height: space.s4, borderRadius: radius.pill, backgroundColor: colors.line, alignSelf: 'center', marginBottom: space.s20 }} />
          <ScrollView style={{ flexGrow: 0 }}>{children}</ScrollView>
        </View>
      </View>
    </Modal>
  );
}

export interface ConfirmSheetProps {
  visible: boolean;
  onClose: () => void;
  title: string;
  message: string;
  confirmLabel: string;
  onConfirm: () => void;
  cancelLabel?: string;
  /** 제목 위 가운데 그림 */
  leading?: ReactNode;
}

/** 한 번 더 묻는 시트. 확인을 누르면 닫고 나서 onConfirm */
export function ConfirmSheet({ visible, onClose, title, message, confirmLabel, onConfirm, cancelLabel = '취소', leading }: ConfirmSheetProps) {
  return (
    <Sheet visible={visible} onClose={onClose}>
      {leading ? <View style={{ alignItems: 'center', marginBottom: space.s16 }}>{leading}</View> : null}
      <Text size="title3" weight="heavy" leading="tight" keepAll accessibilityRole="header">
        {title}
      </Text>
      <Text color="sub" leading="normal" keepAll style={{ marginTop: space.s8, marginBottom: space.s24 }}>
        {message}
      </Text>
      <PrimaryCta
        label={confirmLabel}
        onPress={() => {
          onClose();
          onConfirm();
        }}
      />
      <View style={{ height: space.s6 }} />
      <SubtleButton label={cancelLabel} onPress={onClose} />
    </Sheet>
  );
}
