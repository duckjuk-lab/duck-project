import { useState } from 'react';
import { View } from 'react-native';
import { adFood, adLengthSeconds, boxName, type BoxSource } from '@dukbune/core';
import { DividedRow, Emoji, Sheet, SmallPrimaryButton, isLargeText, SubtleButton, Tap, Text, TitleSub, colors, radius, showToast, size, space } from '@dukbune/ui';
import { useRewardHaptic } from '../app/haptics';
import { adErrorMessage, adMissMessage } from '../app/server';
import type { useToday } from '../app/today';

type Today = ReturnType<typeof useToday>;

const stripEmojiSize = 32;
const rowEmojiSize = 32;

/**
 * 미션 상자 열기와 상자 목록 (확정안 3-5). Flutter: rewards/presentation/mission_box_sheet.dart
 * 상자는 보상형 광고를 끝까지 보면 열리고, 간식 광고 횟수·대기와 따로 센다. 안 연 상자는 오늘 자정까지 둔다.
 */
export function useMissionBoxes(today: Today) {
  const haptic = useRewardHaptic();
  const [listOpen, setListOpen] = useState(false);
  const open = (b: BoxSource) => {
    if (today.openBox.isPending) return;
    today.openBox.mutate(b, {
      onSuccess: (r) => {
        setListOpen(false);
        if (r.kind !== 'rewarded') return showToast(adMissMessage(r.reason));
        haptic();
        showToast(`${boxName(b)}에서 먹이 ${r.food}개${r.pointsPending > 0 ? `와 ${r.pointsPending}P` : ''}가 나왔어요`);
      },
      onError: (e) => {
        setListOpen(false);
        showToast(adErrorMessage(e));
      },
    });
  };
  const openList = () => (today.earned.length > 0 ? setListOpen(true) : showToast('출석·밥 시간·퀴즈를 하면 상자가 와요'));
  return { open, openList, sheet: <BoxListSheet visible={listOpen} onClose={() => setListOpen(false)} today={today} onOpen={open} /> };
}

/**
 * 오늘 할 일 카드 안에서 알리는 줄. 하나면 바로 열고, 여러 개면 목록을 연다.
 * 토스 검수는 화면에 들어오자마자 뜨는 시트를 금지해서 시트 대신 카드 안에 둔다. 안 눌러도 자정까지 남아 있다.
 */
export function UnopenedBoxes({ today, boxes }: { today: Today; boxes: ReturnType<typeof useMissionBoxes> }) {
  const [first] = today.unopened;
  const count = today.unopened.length;
  if (!today.boxesAvailable || !first) return null;
  const one = count === 1;
  const stacked = isLargeText();
  const title = one ? `${boxName(first)}가 도착했어요` : `열지 않은 상자 ${count}`;
  return (
    <View testID="unopened-boxes" style={{ marginTop: space.s14, paddingLeft: space.s14, paddingRight: space.s10, paddingVertical: stacked ? space.s12 : space.s4, borderRadius: radius.tile, backgroundColor: colors.primaryTint, flexDirection: stacked ? 'column' : 'row', alignItems: stacked ? 'flex-start' : 'center' }}>
      {stacked ? null : <Emoji name="wrapped-gift" size={stripEmojiSize} />}
      <View style={stacked ? null : { flex: 1, marginHorizontal: space.s10 }}>
        <TitleSub title={title} sub={`광고 보면 먹이 ${adFood}개`} titleSize="body" titleWeight="heavy" />
      </View>
      {one ? (
        <SmallPrimaryButton label={`열기 · ${adLengthSeconds}초`} accessibilityLabel={`${boxName(first)}, 광고 보고 열기, ${adLengthSeconds}초`} onPress={() => boxes.open(first)} testID="open-box" />
      ) : (
        <SmallPrimaryButton label="상자 보기" accessibilityLabel={`열지 않은 상자 ${count}개 보기`} onPress={boxes.openList} testID="open-box-list" />
      )}
    </View>
  );
}

/** `열지 않은 상자 2` 배지. 누르면 상자 목록 */
export function UnopenedBadge({ count, onPress }: { count: number; onPress: () => void }) {
  if (count === 0) return null;
  return (
    <Tap plain onPress={onPress} accessibilityLabel={`열지 않은 상자 ${count}개 보기`} testID="unopened-badge" style={{ minHeight: size.iconButton, justifyContent: 'center' }}>
      <View style={{ paddingHorizontal: space.s10, paddingVertical: space.s4, borderRadius: radius.pill, backgroundColor: colors.primaryTint }}>
        <Text size="label" weight="bold" color="primaryStrong">{`열지 않은 상자 ${count}`}</Text>
      </View>
    </Tap>
  );
}

/** 오늘 받은 상자 목록. 상자마다 광고 1번 */
function BoxListSheet({ visible, onClose, today, onOpen }: { visible: boolean; onClose: () => void; today: Today; onOpen: (b: BoxSource) => void }) {
  return (
    <Sheet visible={visible} onClose={onClose}>
      <Text size="title3" weight="heavy" accessibilityRole="header">
        오늘 받은 미션 상자
      </Text>
      <Text size="label" color="sub" leading="normal" keepAll style={{ marginTop: space.s6, marginBottom: space.s12 }}>
        출석·밥 시간·퀴즈를 하면 상자가 와요. 안 연 상자는 오늘 자정까지 보관해요
      </Text>
      {today.earned.map((b, i) => {
        const opened = today.opened.has(b);
        return (
          <DividedRow key={b} paddingVertical={space.s6} showDivider={i < today.earned.length - 1}>
            <View testID={`box-${b}`} style={{ flexDirection: 'row', alignItems: 'center', minHeight: size.iconButton }}>
              <Emoji name="wrapped-gift" size={rowEmojiSize} />
              <View style={{ flex: 1, marginHorizontal: space.s12 }}>
                <TitleSub title={boxName(b)} sub={opened ? '열었어요' : `광고 보면 먹이 ${adFood}개`} />
              </View>
              {opened ? null : <SmallPrimaryButton label={`열기 · ${adLengthSeconds}초`} accessibilityLabel={`${boxName(b)}, 광고 보고 열기, ${adLengthSeconds}초`} onPress={() => onOpen(b)} testID={`open-${b}`} />}
            </View>
          </DividedRow>
        );
      })}
      <View style={{ marginTop: space.s12 }}>
        <SubtleButton label="나중에 열기" onPress={onClose} />
      </View>
    </Sheet>
  );
}
