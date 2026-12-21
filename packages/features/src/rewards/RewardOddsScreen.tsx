import { View } from 'react-native';
import { adBonusOdds, adFood, attendanceCycle, attendanceFood, attendanceGiftPoints, attendancePoints, defaultRouletteOdds, quizFood, quizPoints } from '@dukbune/core';
import { DividedRow, FlowScaffold, Text, TitleSub, colors, radius, space } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';
import { rouletteLoweredOdds, useSample } from '../sample/store';
import { OddsTable } from './RewardParts';

/** 보상 확률 모음: 랜덤 보상의 확률과 정해진 보상. Flutter: rewards/presentation/reward_odds_screen.dart */
export function RewardOddsScreen() {
  const nav = useNavigator();
  const lowered = useSample((s) => s.oddsLowered);
  const odds = lowered ? rouletteLoweredOdds : defaultRouletteOdds;
  return (
    <FlowScaffold title="보상 확률" onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s32 }}>
        <Heading title="광고 보너스" sub={`오늘의 미션 광고 1번마다, 먹이 ${adFood}개와 함께`} />
        <OddsTable rows={adBonusOdds} />
        <View style={{ height: space.s32 }} />
        <Heading title="오늘의 룰렛" sub="오늘의 미션을 다 하면 무료 1번, 광고 보면 한 번 더" />
        {lowered ? (
          <View style={{ marginBottom: space.s8, padding: space.s14, borderRadius: radius.tile, backgroundColor: colors.primaryTint }}>
            <TitleSub title="오늘은 확률이 바뀌었어요" sub="오늘은 보상이 많이 나가서 확률을 잠깐 낮췄어요. 아래가 오늘 확률이에요." titleSize="body" titleWeight="heavy" />
          </View>
        ) : null}
        <OddsTable rows={odds.map((o) => ({ label: `${o.points}P`, percent: o.percent }))} />
        {lowered ? (
          <Text size="caption" color="sub" keepAll style={{ marginTop: space.s8 }}>{`평소 확률: ${defaultRouletteOdds.map((o) => `${o.points}P ${o.percent}%`).join(' · ')}`}</Text>
        ) : null}
        <View style={{ height: space.s32 }} />
        <Heading title="정해진 보상" sub="확률 없이 늘 같아요" />
        <Fixed label="출석" value={`${attendancePoints}P + 먹이 ${attendanceFood}개`} />
        <Fixed label={`${attendanceCycle}일째 출석 상자`} value={`${attendanceGiftPoints}P (광고 보면 2배)`} />
        <Fixed label="퀴즈 정답" value={`${quizPoints}P + 먹이 ${quizFood}개`} />
        <Text size="caption" color="sub" keepAll style={{ marginTop: space.s16 }}>
          확률은 운영 상황에 따라 바뀔 수 있고, 바뀌면 공지로 알려드려요.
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
