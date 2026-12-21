import { useEffect, useRef, useState, type ReactNode } from 'react';
import { View } from 'react-native';
import { attendanceFood, josaRo, petGrowth, quizDone, quizFood } from '@dukbune/core';
import { EmojiCircle, EmojiTile, Icon, PrimaryCta, Sheet, Tap, Text, TitleSub, colors, duration, radius, showToast, space, type ColorName, type EmojiName } from '@dukbune/ui';
import { useRewardHaptic } from '../app/haptics';
import { routes, useNavigator } from '../app/navigation';
import { useQuiz } from '../app/quiz';
import { useAttendance, usePet, useWallet } from '../app/server';
import { useGoTab } from '../app/tabs';
import { useFeedBatch } from '../home/useFeedBatch';

const sheetCircle = 80;
const sheetEmojiSize = 52;
const rowEmojiSize = 28;

/**
 * 먹이 1개 주기 (홈·펫 탭·보상 화면이 함께 쓴다). Flutter: pet/presentation/feed_action.dart
 * 주었으면 true. 먹이가 없으면 모으는 방법을 보여 주고 false.
 * 한 번 누르면 1개, 길게 누르면 손을 뗄 때까지 연속으로 준다. 먹이가 떨어지거나 단계가 오르면 멈춘다 (확정안 #9).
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
    if (after.stage > before.stage) {
      stop();
      nav.push(routes.petStageUp);
    }
    return true;
  };

  // 연속으로 주는 동안에도 늘 최신 먹이 수로 센다
  const latest = useRef(feed);
  const timer = useRef<ReturnType<typeof setInterval> | null>(null);
  function stop() {
    if (timer.current) clearInterval(timer.current);
    timer.current = null;
  }
  useEffect(() => {
    latest.current = feed;
  });
  useEffect(() => stop, []);
  const holdStart = () => {
    stop();
    timer.current = setInterval(() => {
      if (!latest.current()) stop();
    }, duration.feedHold);
    if (!latest.current()) stop();
  };

  return {
    feed,
    holdStart,
    holdEnd: stop,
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
  const goTab = useGoTab();
  // 오늘 이미 한 것은 권하지 않는다. 광고는 혜택 탭에서만 권한다 (확정안 #9). 출석 버튼이 없는 화면(보상 화면)에서는 홈으로 보낸다
  const canAttend = attendance.isSuccess && !attendance.state.attendedToday;
  const canQuiz = !quizDone(quiz.state);
  const ways = [canAttend && '출석', canQuiz && '퀴즈'].filter((w) => w !== false);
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
          {ways.length > 0 ? `${josaRo(ways.join(', '))} 먹이를 모을 수 있어요` : `내일 출석하면 먹이 ${attendanceFood}개를 받아요`}
        </Text>
      </View>
      {canAttend ? <Shortcut emoji="spiral-calendar" tile="primaryTint" title="출석체크" sub={`먹이 ${attendanceFood}개`} onPress={go(onAttend ?? (() => goTab('home')))} /> : null}
      {canQuiz ? <Shortcut emoji="red-question-mark" tile="tileYellow" title="오늘의 퀴즈" sub={`맞히면 먹이 ${quizFood}개 + 포인트`} onPress={go(() => nav.push(routes.quiz))} /> : null}
      {ways.length === 0 ? <PrimaryCta label="확인" testID="no-food-ok" onPress={onClose} /> : null}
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
