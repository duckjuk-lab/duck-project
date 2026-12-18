import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import {
  adDailyLimit,
  adFood,
  attendanceCycle,
  attendanceGiftPoints,
  attendancePoints,
  formatNumber,
  quizDone,
  quizFood,
  quizPoints,
} from '@dukbune/core';
import { AttendanceStamp, colors, MissionRow, radius, SmallPrimaryButton, space, Text } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { useQuiz } from '../app/quiz';
import { adMissMessage, snackAdPlacement, useAdAvailable, useAdUsed, useAttendance, useWallet, useWatchAd } from '../app/server';
import { useAttendanceFlow } from './useAttendanceFlow';

/**
 * 혜택 탭. Flutter: benefit/presentation/benefit_screen.dart
 * 1차 미니앱: 오늘 받은 것 · 출석체크 · 광고 보고 먹이 · 오늘의 퀴즈.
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
  const solved = quizDone(quiz.state);

  const showAd = () =>
    watchAd.mutate(undefined, {
      onSuccess: (r) => setNotice(r.kind === 'rewarded' ? `먹이 ${r.food}개를 받았어요` : adMissMessage(r.reason)),
      onError: () => setNotice('지금은 광고를 볼 수 없어요. 잠시 뒤 다시 해 주세요'),
    });

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.bg }} contentContainerStyle={{ padding: space.s16, gap: space.s12 }} testID="benefit">
      <Text size="headline2" weight="heavy" accessibilityRole="header" style={{ paddingTop: space.s4 }}>
        혜택
      </Text>

      {/* 오늘 받은 것 */}
      <View style={{ flexDirection: 'row', backgroundColor: colors.surface, borderRadius: radius.cardLg, padding: space.s20 }}>
        {[
          { label: '오늘 받은 포인트', value: `${formatNumber(wallet.data?.pointsToday ?? 0)}P` },
          { label: '오늘 받은 먹이', value: `${formatNumber(wallet.data?.foodToday ?? 0)}개` },
        ].map((c) => (
          <View key={c.label} style={{ flex: 1 }} accessible accessibilityLabel={`${c.label} ${c.value}`}>
            <Text size="label" color="sub">
              {c.label}
            </Text>
            <Text size="title3" weight="heavy" style={{ marginTop: space.s4 }}>
              {c.value}
            </Text>
          </View>
        ))}
      </View>

      {/* 출석체크 */}
      <View style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, padding: space.s20 }}>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <View style={{ flex: 1 }}>
            <Text size="title5" weight="heavy">
              출석체크
            </Text>
            <Text size="label" color="sub" style={{ marginTop: space.s4 }}>
              {`매일 ${attendancePoints}P, ${attendanceCycle}일째엔 ${attendanceGiftPoints}P 상자`}
            </Text>
          </View>
          {state.attendedToday ? (
            <SmallPrimaryButton label="출석 완료" onPress={() => nav.push(routes.attendance)} />
          ) : attendFlow.ready ? (
            <SmallPrimaryButton label="출석하기" onPress={attendFlow.start} />
          ) : null}
        </View>
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', marginTop: space.s16 }}>
          {Array.from({ length: attendanceCycle }, (_, i) => {
            const d = i + 1;
            return <AttendanceStamp key={d} size={38} label={`${d}일`} state={d <= shownCycle ? 'done' : d === attendanceCycle ? 'gift' : 'upcoming'} />;
          })}
        </View>
        {attendFlow.error ? (
          <Text size="label" color="danger" style={{ marginTop: space.s12 }} accessibilityLiveRegion="polite">
            {attendFlow.error}
          </Text>
        ) : null}
      </View>

      {/* 오늘 받기 */}
      <View style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, paddingHorizontal: space.s20, paddingTop: space.s20, paddingBottom: space.s6 }}>
        <Text size="title5" weight="heavy">
          오늘 받기
        </Text>
        <Text size="label" color="sub" style={{ marginTop: space.s4 }}>
          {adsAvailable ? '광고·퀴즈·출석으로 매일 조금씩' : '퀴즈·출석으로 매일 조금씩'}
        </Text>
        <View style={{ marginTop: space.s8 }}>
          {adsAvailable ? (
            <MissionRow
              emoji="television"
              tile="tileSky"
              title={`광고 보고 먹이 ${adFood}개`}
              sub={adDone ? '오늘은 다 봤어요' : `오늘 ${adDailyLimit}번 중 ${adsWatched}번 봤어요`}
              onPress={adDone || watchAd.isPending ? undefined : showAd}
              testID="benefit-watch-ad"
            />
          ) : null}
          <MissionRow
            emoji="red-question-mark"
            tile="tileYellow"
            title="오늘의 퀴즈"
            sub={solved ? '오늘 풀었어요' : `정답이면 ${quizPoints}P + 먹이 ${quizFood}개`}
            onPress={() => nav.push(routes.quiz)}
            showDivider={false}
            testID="benefit-quiz"
          />
        </View>
      </View>

      {notice ? (
        <View style={{ padding: space.s14, backgroundColor: colors.inverse, borderRadius: radius.tile }}>
          <Text weight="semibold" color="onPrimary" accessibilityLiveRegion="polite">
            {notice}
          </Text>
        </View>
      ) : null}
      {attendFlow.sheet}
    </ScrollView>
  );
}
