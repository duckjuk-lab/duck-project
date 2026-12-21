import { View } from 'react-native';
import { todayBoxFood } from '@dukbune/core';
import { Emoji, Icon, ProgressBar, SmallPrimaryButton, Tap, TapOrView, Text, TitleSub, colors, radius, showToast, size, space, stroke } from '@dukbune/ui';
import { useRewardHaptic } from '../app/haptics';
import { useGoPetSection } from '../app/tabs';
import { useToday, type TodayTask } from '../app/today';

/** 상자 그림 */
const boxEmojiSize = 40;

function useOpenBox() {
  const { openTodayBox } = useToday();
  const haptic = useRewardHaptic();
  return () => {
    if (openTodayBox.isPending) return;
    openTodayBox.mutate(undefined, {
      onSuccess: () => {
        haptic();
        showToast(`먹이 ${todayBoxFood}개를 받았어요. 내일 또 만나요!`);
      },
      onError: () => showToast('상자를 열지 못했어요. 잠시 뒤 다시 해 주세요'),
    });
  };
}

/** 홈 "오늘 할 일 2/4" 카드. 누르면 펫 탭 목록으로. Flutter: TodayTasksCard */
export function TodayTasksCard() {
  const goPet = useGoPetSection();
  const { tasks, done, todayBoxOpened: opened } = useToday();
  const openBox = useOpenBox();
  const all = done === tasks.length;
  const sub = opened ? '오늘 상자를 열었어요. 내일 또 만나요!' : all ? '다 했어요! 오늘 상자를 열어 보세요' : `다 하면 오늘 상자에서 먹이 ${todayBoxFood}개`;
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center', backgroundColor: colors.surface, borderRadius: radius.cardLg, paddingHorizontal: space.cardPad, paddingVertical: space.s18 }}>
      <Tap onPress={() => goPet('tasks')} accessibilityLabel={`오늘 할 일 ${tasks.length}개 중 ${done}개 했어요. ${sub}`} testID="today-card" style={{ flex: 1 }}>
        <Text size="title4" weight="heavy">{`오늘 할 일 ${done}/${tasks.length}`}</Text>
        <Text size="label" color="sub" keepAll style={{ marginTop: space.s4, marginBottom: space.s10 }}>
          {sub}
        </Text>
        <ProgressBar value={done / tasks.length} />
      </Tap>
      <View style={{ marginLeft: space.s16 }}>{all && !opened ? <SmallPrimaryButton label="상자 열기" onPress={openBox} testID="open-today-box" /> : <Emoji name="wrapped-gift" size={boxEmojiSize} />}</View>
    </View>
  );
}

/** 펫 탭 "오늘 할 일" 목록 + 오늘 상자. 아직 안 한 일을 누르면 바로 하러 간다. Flutter: TodayTaskList */
export function TodayTaskList({ onTask }: { onTask: (id: TodayTask['id']) => void }) {
  const { tasks, done, todayBoxOpened: opened } = useToday();
  const openBox = useOpenBox();
  const ready = done === tasks.length && !opened;
  return (
    <View>
      {tasks.map((t) => (
        <TapOrView
          key={t.id}
          onPress={t.done ? null : () => onTask(t.id)}
          accessibilityLabel={`${t.title}, ${t.done ? '완료' : '아직'}`}
          testID={`task-${t.id}`}
          style={{ minHeight: size.iconButton, paddingVertical: space.s12, flexDirection: 'row', alignItems: 'center', borderBottomWidth: stroke.line, borderBottomColor: colors.line }}
        >
          <Check done={t.done} />
          <Text size="bodyLarge" weight="bold" color={t.done ? 'sub' : 'ink'} keepAll style={{ flex: 1, marginLeft: space.s12 }}>
            {t.title}
          </Text>
          {t.goal ? <Text size="label" weight="bold" color="sub">{`${t.current}/${t.goal}`}</Text> : null}
          {t.done ? null : (
            <View style={{ marginLeft: space.s8 }}>
              <Icon name="chevronRight" size="sm" color="chevron" />
            </View>
          )}
        </TapOrView>
      ))}
      <View style={{ marginTop: space.s16, padding: space.s16, borderRadius: radius.cardSm, backgroundColor: ready ? colors.primaryTint : colors.bg, flexDirection: 'row', alignItems: 'center' }}>
        <Emoji name="wrapped-gift" size={boxEmojiSize} />
        <View style={{ flex: 1, marginLeft: space.s12 }}>
          <TitleSub title={opened ? '오늘 상자를 열었어요' : '오늘 상자'} sub={opened ? '내일 또 만나요!' : `${tasks.length}개를 다 하면 먹이 ${todayBoxFood}개`} />
        </View>
        {ready ? <SmallPrimaryButton label="열기" onPress={openBox} /> : null}
      </View>
    </View>
  );
}

function Check({ done }: { done: boolean }) {
  return (
    <View
      style={{
        width: size.check,
        height: size.check,
        borderRadius: radius.pill,
        alignItems: 'center',
        justifyContent: 'center',
        backgroundColor: done ? colors.primary : colors.surface,
        borderWidth: done ? 0 : stroke.selected,
        borderColor: colors.borderSoft,
      }}
    >
      {done ? <Icon name="check" size="sm" color="onPrimary" strokeWidth="bold" /> : null}
    </View>
  );
}
