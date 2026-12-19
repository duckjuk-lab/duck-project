import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import {
  adDailyLimit,
  adFood,
  attendanceCycle,
  attendanceGiftPoints,
  daysToAttendanceGift,
  formatNumber,
  quizDone,
  quizFood,
  quizPoints,
} from '@dukbune/core';
import { Art, AttendanceStamp, Card, colors, GrayWideButton, MissionRow, PrimaryCta, radius, space, StampRow, Text } from '@dukbune/ui';
import { loadOf, LoadView } from '../app/load';
import { routes, useNavigator } from '../app/navigation';
import { useQuiz } from '../app/quiz';
import { adErrorMessage, adMissMessage, snackAdPlacement, useAdAvailable, useAdUsed, useAttendance, useWallet, useWatchAd } from '../app/server';
import { useAttendanceFlow } from './useAttendanceFlow';

/**
 * 혜택 탭. Flutter: benefit/presentation/benefit_screen.dart
 * 1차 미니앱: 출석체크(주인공) · 광고 보고 먹이 · 오늘의 퀴즈 · 오늘 받은 것.
 * 빠진 것: 룰렛(서버 RPC·광고 포인트 정책 뒤), 브랜드 퀴즈·퀴즈 시리즈(2차), 포인트 충전소(앱만), 제휴 상품·쇼핑 적립(교환 플래그 뒤)
 */
export function BenefitScreen() {
  const nav = useNavigator();
  const wallet = useWallet();
  const attendance = useAttendance();
  const attendFlow = useAttendanceFlow();
  const quiz = useQuiz('daily');
  const watchAd = useWatchAd(snackAdPlacement);
  const adsWatched = useAdUsed(snackAdPlacement);
  const adsAvailable = useAdAvailable(snackAdPlacement);
  const [notice, setNotice] = useState<string | null>(null);
  const { state } = attendance;
  const inCycle = state.streak === 0 ? 0 : ((state.streak - 1) % attendanceCycle) + 1;
  const shownCycle = state.attendedToday ? inCycle : state.brokenStreak > 0 ? 0 : inCycle;
  const adDone = adsWatched >= adDailyLimit;
  const daysToGift = daysToAttendanceGift(state);
  // 오늘 출석 전이면 오늘도 세어야 한다
  const visitsLeft = state.attendedToday ? daysToGift : daysToGift + 1;
  const giftLine =
    daysToGift > 0
      ? `${visitsLeft}번 더 출석하면 ${attendanceGiftPoints}P 상자를 받아요`
      : state.attendedToday
        ? `${attendanceGiftPoints}P 상자를 받았어요. 내일부터 다시 모아요`
        : `오늘 출석하면 ${attendanceGiftPoints}P 상자를 받아요`;
  const solved = quizDone(quiz.state);

  const showAd = () =>
    watchAd.mutate(undefined, {
      onSuccess: (r) => setNotice(r.kind === 'rewarded' ? `먹이 ${r.food}개를 받았어요` : adMissMessage(r.reason)),
      onError: (e) => setNotice(adErrorMessage(e)),
    });

  const load = loadOf(wallet, attendance);
  if (load.state !== 'ready') return <LoadView load={load} />;

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.bg }} contentContainerStyle={{ padding: space.s16, gap: space.s12 }} testID="benefit">
      <Text size="headline" weight="bold" accessibilityRole="header" style={{ paddingTop: space.s4 }}>
        혜택
      </Text>

      {/* 출석체크: 이 탭의 주인공. 채운 버튼은 여기 하나만 */}
      <Card>
        <Text size="subtitle" weight="bold" accessibilityRole="header">
          출석체크
        </Text>
        <Text size="label" color="sub" style={{ marginTop: space.s4 }}>
          {giftLine}
        </Text>
        <View style={{ marginTop: space.s20, marginBottom: space.s20 }}>
          <StampRow done={shownCycle} total={attendanceCycle}>
            {Array.from({ length: attendanceCycle }, (_, i) => {
              const d = i + 1;
              return <AttendanceStamp key={d} size={38} label={`${d}일`} state={d <= shownCycle ? 'done' : d === attendanceCycle ? 'gift' : 'upcoming'} />;
            })}
          </StampRow>
        </View>
        {state.attendedToday ? (
          <GrayWideButton label="오늘 출석 완료" onPress={() => nav.push(routes.attendance)} />
        ) : (
          <PrimaryCta inCard label={attendFlow.pending ? '출석하는 중…' : '출석하기'} onPress={attendFlow.ready && !attendFlow.pending ? attendFlow.start : null} />
        )}
        {attendFlow.error ? (
          <Text size="label" color="danger" style={{ marginTop: space.s12 }} announce="show">
            {attendFlow.error}
          </Text>
        ) : null}
      </Card>

      {/* 더 받기 */}
      <Card style={{ paddingBottom: space.s6 }}>
        <Text size="subtitle" weight="bold" accessibilityRole="header">
          더 받기
        </Text>
        <View style={{ marginTop: space.s8 }}>
          {adsAvailable ? (
            <MissionRow
              art="video"
              tile="tileSky"
              title={`광고 보고 먹이 ${adFood}개`}
              sub={watchAd.isPending ? '잠시만 기다려 주세요…' : adDone ? '오늘은 다 봤어요' : `오늘 ${adDailyLimit}번 중 ${adsWatched}번 봤어요`}
              onPress={adDone || watchAd.isPending ? undefined : showAd}
              testID="benefit-watch-ad"
            />
          ) : null}
          <MissionRow
            art="quiz"
            tile="tileYellow"
            title="오늘의 퀴즈"
            sub={solved ? '오늘 풀었어요' : `정답이면 ${quizPoints}P + 먹이 ${quizFood}개`}
            onPress={() => nav.push(routes.quiz)}
            showDivider={false}
            testID="benefit-quiz"
          />
        </View>
      </Card>

      {/* 오늘 받은 것 */}
      <Card>
        <Text size="subtitle" weight="bold" accessibilityRole="header">
          오늘 받은 것
        </Text>
        {(
          [
            { art: 'coin', label: '포인트', value: `${formatNumber(wallet.data?.pointsToday ?? 0)}P` },
            { art: 'food', label: '먹이', value: `${formatNumber(wallet.data?.foodToday ?? 0)}개` },
          ] as const
        ).map((c) => (
          <View key={c.label} style={{ flexDirection: 'row', alignItems: 'center', marginTop: space.s14 }} accessible accessibilityLabel={`오늘 받은 ${c.label} ${c.value}`}>
            <Art name={c.art} size={24} />
            <Text color="sub" style={{ marginLeft: space.s10, flex: 1 }}>
              {c.label}
            </Text>
            <Text weight="bold">{c.value}</Text>
          </View>
        ))}
      </Card>

      {notice ? (
        <View style={{ padding: space.s14, backgroundColor: colors.ink, borderRadius: radius.tile }}>
          <Text weight="semibold" color="onFill" announce="show">
            {notice}
          </Text>
        </View>
      ) : null}
      {attendFlow.sheet}
    </ScrollView>
  );
}
