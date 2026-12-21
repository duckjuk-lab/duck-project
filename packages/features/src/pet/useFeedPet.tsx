import { useState, type ReactNode } from 'react';
import { View } from 'react-native';
import { adFood, attendanceFood, petGrowth, quizDone, quizFood } from '@dukbune/core';
import { EmojiCircle, EmojiTile, Icon, Sheet, Tap, Text, TitleSub, colors, radius, showToast, space, type ColorName, type EmojiName } from '@dukbune/ui';
import { useRewardHaptic } from '../app/haptics';
import { routes, useNavigator } from '../app/navigation';
import { useQuiz } from '../app/quiz';
import { useAttendance, usePet, useWallet } from '../app/server';
import { useGoTab } from '../app/tabs';
import { useFeedBatch } from '../home/useFeedBatch';
import { useSnackAd } from '../rewards/useSnackAd';

const sheetCircle = 80;
const sheetEmojiSize = 52;
const rowEmojiSize = 28;

/**
 * 먹이 1개 주기 (홈·펫 탭·보상 화면이 함께 쓴다). Flutter: pet/presentation/feed_action.dart
 * 주었으면 true. 먹이가 없으면 모으는 방법을 보여 주고 false.
 * 이번 먹이로 단계가 오르면 단계 업, 다 자라면 축하 화면을 연다.
 */
export function useFeedPet({ onAttend }: { onAttend?: () => void } = {}) {
  const nav = useNavigator();
  const goTab = useGoTab();
  const wallet = useWallet();
  const pet = usePet();
  const { feedOnce, pending } = useFeedBatch(wallet.data?.food ?? 0, () => showToast('먹이를 주지 못했어요. 잠시 뒤 다시 해 주세요'));
  const [empty, setEmpty] = useState(false);
  const haptic = useRewardHaptic();
  const totalFed = (pet.data?.totalFed ?? 0) + pending;

  const feed = (): boolean => {
    if (!feedOnce()) {
      setEmpty(true);
      return false;
    }
    haptic();
    const before = petGrowth(totalFed);
    const after = petGrowth(totalFed + 1);
    if (!before.grown && after.grown) {
      goTab('pet');
      nav.push(routes.petGrown);
      return false;
    }
    if (after.stage > before.stage) nav.push(routes.petStageUp);
    return true;
  };

  return {
    feed,
    pending,
    totalFed,
    food: Math.max(0, (wallet.data?.food ?? 0) - pending),
    fedToday: (wallet.data?.fedToday ?? 0) + pending,
    sheet: <NoFoodSheet visible={empty} onClose={() => setEmpty(false)} onAttend={onAttend} />,
  };
}

function NoFoodSheet({ visible, onClose, onAttend }: { visible: boolean; onClose: () => void; onAttend?: () => void }) {
  const nav = useNavigator();
  const attendance = useAttendance();
  const quiz = useQuiz('daily');
  const ad = useSnackAd();
  const go = (action: () => void) => () => {
    onClose();
    action();
  };
  return (
    <Sheet visible={visible} onClose={onClose}>
      <View style={{ alignItems: 'center' }}>
        <EmojiCircle name="bowl-with-spoon" color="bg" circleSize={sheetCircle} emojiSize={sheetEmojiSize} />
        <Text size="title3" weight="heavy" align="center" accessibilityRole="header" style={{ marginTop: space.s16 }}>
          먹이가 다 떨어졌어요
        </Text>
        <Text color="sub" align="center" keepAll style={{ marginTop: space.s6, marginBottom: space.s20 }}>
          출석, 광고, 퀴즈로 먹이를 모을 수 있어요
        </Text>
      </View>
      {onAttend && !attendance.state.attendedToday ? <Shortcut emoji="spiral-calendar" tile="primaryTint" title="출석체크" sub={`먹이 ${attendanceFood}개`} onPress={go(onAttend)} /> : null}
      {ad.available ? <Shortcut emoji="television" tile="tileSky" title="광고 보기" sub={`먹이 ${adFood}개 + 포인트`} onPress={go(ad.watch)} /> : null}
      {quizDone(quiz.state) ? null : <Shortcut emoji="red-question-mark" tile="tileYellow" title="오늘의 퀴즈" sub={`맞히면 먹이 ${quizFood}개 + 포인트`} onPress={go(() => nav.push(routes.quiz))} />}
    </Sheet>
  );
}

function Shortcut({ emoji, tile, title, sub, onPress }: { emoji: EmojiName; tile: ColorName; title: string; sub: string; onPress: () => void }): ReactNode {
  return (
    <Tap onPress={onPress} accessibilityLabel={`${title}, ${sub}`} style={{ marginBottom: space.s8, backgroundColor: colors.bg, borderRadius: radius.tile, padding: space.s14, flexDirection: 'row', alignItems: 'center' }}>
      <EmojiTile name={emoji} color={tile} emojiSize={rowEmojiSize} />
      <View style={{ flex: 1, marginLeft: space.s14 }}>
        <TitleSub title={title} sub={sub} />
      </View>
      <Icon name="chevronRight" color="chevron" />
    </Tap>
  );
}
