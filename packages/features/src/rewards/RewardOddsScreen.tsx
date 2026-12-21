import { View } from 'react-native';
import { adBonusOdds, adFood, attendanceCycle, attendanceFood, attendanceGiftPoints, attendancePoints, quizFood, quizPoints } from '@dukbune/core';
import { DividedRow, FlowScaffold, Text, TitleSub, colors, radius, space } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';
import { useRouletteOdds } from '../app/server';
import { OddsTable } from './RewardParts';

/** 보상 확률 모음: 랜덤 보상의 확률과 정해진 보상. Flutter: rewards/presentation/reward_odds_screen.dart */
export function RewardOddsScreen() {
  const nav = useNavigator();
  const { odds, upcoming } = useRouletteOdds();
  return (
    <FlowScaffold title="보상 확률" onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s32 }}>
        <Heading title="광고 보너스" sub={`오늘의 미션 광고 1번마다, 먹이 ${adFood}개와 함께`} />
        <OddsTable rows={adBonusOdds} />
        <View style={{ height: space.s32 }} />
        <Heading title="오늘의 룰렛" sub="오늘의 미션을 다 하면 무료 1번, 광고 보면 한 번 더" />
        <OddsTable rows={odds.map((o) => ({ label: `${o.points}P`, percent: o.percent }))} />
        {upcoming ? (
          <View testID="odds-upcoming" style={{ marginTop: space.s8, padding: space.s14, borderRadius: radius.tile, backgroundColor: colors.primaryTint }}>
            <TitleSub title={`${upcoming.from.getMonth() + 1}월 ${upcoming.from.getDate()}일부터 확률이 바뀌어요`} sub={`바뀐 뒤: ${upcoming.odds.map((o) => `${o.points}P ${o.percent}%`).join(' · ')}`} titleSize="body" titleWeight="heavy" />
          </View>
        ) : null}
        <View style={{ height: space.s32 }} />
        <Heading title="정해진 보상" sub="확률 없이 늘 같아요" />
        <Fixed label="출석" value={`${attendancePoints}P + 먹이 ${attendanceFood}개`} />
        <Fixed label={`${attendanceCycle}일째 출석 상자`} value={`${attendanceGiftPoints}P (광고 보면 2배)`} />
        <Fixed label="퀴즈 정답" value={`${quizPoints}P + 먹이 ${quizFood}개`} />
        <Text size="caption" color="sub" keepAll style={{ marginTop: space.s16 }}>
          확률은 자동으로 바뀌지 않아요. 바꿀 때는 3일 전에 공지로 알려드려요.
        </Text>
      </View>
    </FlowScaffold>
  );
}

const Heading = ({ title, sub }: { title: string; sub: string }) => (
  <View style={{ marginBottom: space.s6 }}>
    <TitleSub title={title} sub={sub} titleSize="subtitle" titleWeight="heavy" />
  </View>
);

const Fixed = ({ label, value }: { label: string; value: string }) => (
  <DividedRow paddingVertical={space.s12} accessibilityLabel={`${label}, ${value}`}>
    <View style={{ flexDirection: 'row' }}>
      <Text style={{ flex: 1 }}>{label}</Text>
      <Text weight="bold">{value}</Text>
    </View>
  </DividedRow>
);
