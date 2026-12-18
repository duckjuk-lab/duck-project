import { FlatList, Modal, Pressable, View } from 'react-native';
import { birthYearChoices } from '@dukbune/core';
import { colors, radius, size, space, Tap, Text } from '@dukbune/ui';
import { useClock } from '../app/api';

const listHeight = 320;

/** 출생연도 고르기 시트. 고르면 onPick, 바깥을 누르면 닫힌다 (확정안 #11) */
export function BirthYearSheet({ visible, onPick, onClose }: { visible: boolean; onPick: (year: number) => void; onClose: () => void }) {
  const clock = useClock();
  const years = birthYearChoices(clock());
  return (
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onClose}>
      <Pressable style={{ flex: 1, backgroundColor: colors.scrim }} onPress={onClose} accessibilityLabel="닫기" />
      <View style={{ backgroundColor: colors.surface, borderTopLeftRadius: radius.cardLg, borderTopRightRadius: radius.cardLg, padding: space.s20 }}>
        <Text size="title3" weight="heavy">
          출생연도를 골라 주세요
        </Text>
        <Text size="label" color="sub" style={{ marginTop: space.s6 }}>
          나이에 맞는 미션만 보여 드리려고 연도만 받아요
        </Text>
        <FlatList
          style={{ height: listHeight, marginTop: space.s12 }}
          data={years}
          keyExtractor={(y) => String(y)}
          initialNumToRender={20}
          renderItem={({ item }) => (
            <Tap onPress={() => onPick(item)} accessibilityLabel={`${item}년생`} style={{ minHeight: size.buttonMd, alignItems: 'center', justifyContent: 'center' }}>
              <Text size="bodyLarge" weight="bold">{`${item}년`}</Text>
            </Tap>
          )}
        />
      </View>
    </Modal>
  );
}
