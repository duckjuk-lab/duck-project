import { useRef, useState } from 'react';
import { View } from 'react-native';
import { adLabel, addDays, canProtectStreak, startOfDay, streakProtectEveryDays, streakProtectMinDays } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { Emoji, PrimaryCta, Sheet, showToast, space, SubtleButton, Text } from '@dukbune/ui';
import { useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { adMissMessage, useAdAvailable, useAttendance, useCheckIn } from '../app/server';

const sheetEmojiSize = 64;

/** 연속 지키기 광고 자리 */
const protectPlacement = 'streak_protect';

/**
 * 출석하기 (홈·펫 화면이 함께 쓴다). Flutter: rewards/presentation/attend_flow.dart
 * 어제 쉬어서 연속이 끊겼으면 먼저 "연속을 지킬까요?"를 묻는다 (기획서 3-2).
 * 지키기는 광고를 끝까지 봤을 때만 서버에 protect 로 보낸다. 서버가 지킬 수 있는지 다시 확인한다.
 * 광고를 낼 수 없는 동안은 묻지 않는다.
 */
export function useAttendanceFlow() {
  const nav = useNavigator();
  const clock = useClock();
  const platform = usePlatform();
  const attendance = useAttendance();
  const { state } = attendance;
  const checkIn = useCheckIn();
  const adsAvailable = useAdAvailable(protectPlacement);
  const [asking, setAsking] = useState(false);
  /** 지키기 광고를 봤는데 출석을 못 남겼으면, 다시 누를 때 광고를 또 보지 않는다 */
  const adWatched = useRef(false);

  const send = (protect: boolean) =>
    checkIn.mutate(protect, {
      onSuccess: () => {
        adWatched.current = false;
        nav.push(routes.attendance);
      },
      onError: () => showToast('출석을 남기지 못했어요. 잠시 뒤 다시 눌러 주세요'),
    });

  const start = async () => {
    // 서버 기록을 받기 전에는 끊긴 연속을 몰라 지키기를 묻지 못하므로 기다린다
    if (!attendance.isSuccess || state.attendedToday || checkIn.isPending) return;
    if (state.brokenStreak === 0) return send(false);
    if (adWatched.current) return send(true);
    // 광고를 낼 수 없으면(토스 500명 전 등) 지키기를 묻지 않고 새로 시작한다.
    // 아직 확인 중이면 답을 기다린다 (묻지도 않고 연속을 잃지 않게)
    if (adsAvailable || (await platform.ads.isAvailable(protectPlacement).catch(() => true))) setAsking(true);
    else send(false);
  };

  const choose = async (protect: boolean) => {
    setAsking(false);
    if (protect) {
      const shown = await platform.ads.showRewarded(protectPlacement).catch(() => null);
      // 광고를 끝까지 못 보면 출석은 아직 안 한 채로 둔다
      if (!shown?.rewarded) return showToast(shown?.reason === 'closed_early' ? '광고를 끝까지 봐야 연속을 지킬 수 있어요. 출석은 아직 안 했어요' : adMissMessage(shown?.reason ?? 'not_loaded'));
      adWatched.current = true;
    }
    send(protect);
  };

  const now = clock();
  const can = canProtectStreak(state, now);
  const next = state.lastProtectedAt ? addDays(startOfDay(state.lastProtectedAt), streakProtectEveryDays) : null;
  const title = can ? `어제 쉬었어요.\n${state.brokenStreak}일 연속을 지킬까요?` : '어제 쉬어서\n다시 1일째부터 시작해요';
  const message = can
    ? '광고 1번 보면 연속 일수를 이어 갈 수 있어요. 어제 출석 보상은 받을 수 없어요.'
    : next && next > now
      ? `연속 지키기는 7일에 한 번이에요. 다음은 ${next.getMonth() + 1}월 ${next.getDate()}일부터 쓸 수 있어요.`
      : `연속 ${streakProtectMinDays}일 이상일 때 광고 보고 지킬 수 있어요.`;

  const sheet = (
    <Sheet visible={asking} onClose={() => setAsking(false)}>
      <View style={{ alignItems: 'center' }}>
        <Emoji name="spiral-calendar" size={sheetEmojiSize} />
      </View>
      <Text size="title3" weight="heavy" leading="tight" accessibilityRole="header" style={{ marginTop: space.s16 }}>
        {title}
      </Text>
      <Text color="sub" leading="normal" keepAll style={{ marginTop: space.s8 }}>
        {message}
      </Text>
      <View style={{ height: space.s24 }} />
      {can ? (
        <>
          <PrimaryCta label={adLabel('지키기')} onPress={() => void choose(true)} />
          <View style={{ height: space.s6 }} />
          <SubtleButton label="새로 시작하기" onPress={() => void choose(false)} />
        </>
      ) : (
        <PrimaryCta label="1일째 출석하기" onPress={() => void choose(false)} />
      )}
    </Sheet>
  );

  return { start: () => void start(), sheet, ready: attendance.isSuccess, pending: checkIn.isPending };
}
