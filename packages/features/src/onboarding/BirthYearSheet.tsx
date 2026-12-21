import { FlatList } from 'react-native';
import { birthYearChoices } from '@dukbune/core';
import { radius, selectedStyle, Sheet, size, space, Tap, Text } from '@dukbune/ui';
import { useClock } from '../app/api';

const listHeight = 340;
/** 한 줄에 네 해. 처음 보이는 칸에 20~30대까지 들어와 대부분 내리지 않고 고른다 */
const columns = 4;

/** 출생연도 고르기 시트. 고르면 onPick, 바깥을 누르면 닫힌다 (확정안 #11) */
export function BirthYearSheet({ visible, selected, onPick, onClose }: { visible: boolean; selected: number | null; onPick: (year: number) => void; onClose: () => void }) {
  const clock = useClock();
  const years = birthYearChoices(clock());
  return (
    <Sheet visible={visible} onClose={onClose}>
      <Text size="title3" weight="heavy" accessibilityRole="header" keepAll>
        출생연도를 골라 주세요
      </Text>
      <Text size="label" color="sub" style={{ marginTop: space.s6 }} keepAll>
        나이에 맞는 미션만 보여 드리려고 연도만 받아요
      </Text>
      <FlatList
        style={{ height: listHeight, marginTop: space.s16 }}
        data={years}
        numColumns={columns}
        keyExtractor={(y) => String(y)}
        initialNumToRender={10}
        columnWrapperStyle={{ gap: space.s8 }}
        contentContainerStyle={{ gap: space.s8 }}
        renderItem={({ item }) => (
          <Tap
            onPress={() => onPick(item)}
            accessibilityLabel={`${item}년생`}
            selected={item === selected}
            // 마지막 줄이 네 칸을 못 채워도 칸 너비는 같게
            style={{ flex: 1 / columns, minHeight: size.buttonMd, borderRadius: radius.button, alignItems: 'center', justifyContent: 'center', ...selectedStyle(item === selected) }}
          >
            <Text size="body" weight="semibold" compact>
              {item}
            </Text>
          </Tap>
        )}
      />
    </Sheet>
  );
}
