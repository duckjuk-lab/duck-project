import { View } from 'react-native';
import { adBonusOdds, adDailyLimit, adFood, speciesInfo, type PetSpecies } from '@dukbune/core';
import { CountUp, Emoji, FlowScaffold, PopIn, Text, TextLink, colors, radius, showToast, space } from '@dukbune/ui';
import { useHapticOnShow } from '../app/haptics';
import { useNavigator } from '../app/navigation';
import { snackAdPlacement, useAdUsed, usePet } from '../app/server';
import { useSample } from '../sample/store';
import { FeedNowCta, OddsTable } from './RewardParts';

const boxSize = 120;
const boxEmojiSize = 76;

/** 광고 사이 쉬는 시간 (분) */
const cooldownMinutes = 5;

/** 광고 본 뒤 보너스 상자. Flutter: rewards/presentation/ad_bonus_screen.dart */
export function AdBonusScreen() {
  const nav = useNavigator();
  useHapticOnShow();
  const pet = usePet();
  const bonus = useSample((s) => s.lastAdBonus);
  const watched = useAdUsed(snackAdPlacement);
  const name = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies).petName;
  return (
    <FlowScaffold
      leading="close"
      onLeading={nav.back}
      bottom={
        <View>
          <View style={{ flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'center', columnGap: space.s4, marginBottom: space.s4 }}>
            <Text size="label" color="sub">{`다음 광고는 ${cooldownMinutes}분 뒤에 볼 수 있어요.`}</Text>
            <TextLink label="다 되면 알림 받기" weight="bold" color="primaryStrong" onPress={() => showToast('다시 볼 수 있을 때 알려드릴게요')} />
          </View>
          <FeedNowCta />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, alignItems: 'center' }}>
        <View style={{ width: boxSize, height: boxSize, borderRadius: radius.artLg, backgroundColor: colors.primary, alignItems: 'center', justifyContent: 'center' }}>
          <PopIn>
            <Emoji name="wrapped-gift" size={boxEmojiSize} />
          </PopIn>
        </View>
        <Text size="bodyLarge" weight="bold" color="primaryStrong" style={{ marginTop: space.s20 }}>
          보너스 상자를 열었어요
        </Text>
        <CountUp value={bonus} begin={0}>
          {(n) => (
            <Text size="hero" weight="heavy" leading="display" accessibilityRole="header" accessibilityLabel={`${bonus}포인트`} style={{ marginVertical: space.s6 }} testID="ad-bonus-points">
              {`+${n}P`}
            </Text>
          )}
        </CountUp>
        <Text size="bodyLarge" color="sub" align="center" keepAll>{`${name} 먹이 ${adFood}개도 함께 받았어요`}</Text>
        <View style={{ alignSelf: 'stretch', flexDirection: 'row', marginVertical: space.s20, paddingHorizontal: space.s16, paddingVertical: space.s14, borderRadius: radius.tile, backgroundColor: colors.bg }}>
          <Text weight="bold" style={{ flex: 1 }}>
            오늘 본 광고
          </Text>
          <Text weight="bold">{`${watched} / ${adDailyLimit}`}</Text>
        </View>
        <View style={{ alignSelf: 'stretch' }}>
          <Text size="subtitle" weight="heavy" accessibilityRole="header">
            보너스 확률
          </Text>
          <Text size="caption" color="sub" keepAll style={{ marginTop: space.s4, marginBottom: space.s6 }}>
            2026년 12월 8일 기준이에요. 매주 바뀔 수 있어요.
          </Text>
          <OddsTable rows={adBonusOdds} />
        </View>
      </View>
    </FlowScaffold>
  );
}

