import { View } from 'react-native';
import { adBonusOdds, adDailyLimit, adFood, speciesInfo, type PetSpecies } from '@dukbune/core';
import { CountUp, Emoji, FlowScaffold, PopIn, Text, colors, radius, space } from '@dukbune/ui';
import { useHapticOnShow } from '../app/haptics';
import { useNavigator } from '../app/navigation';
import { usePet } from '../app/server';
import { useSample } from '../sample/store';
import { FeedNowCta, OddsTable } from './RewardParts';
import { useSnackAd } from './useSnackAd';

const boxSize = 120;
const boxEmojiSize = 76;


/** 광고 본 뒤 보너스 상자. Flutter: rewards/presentation/ad_bonus_screen.dart */
export function AdBonusScreen() {
  const nav = useNavigator();
  useHapticOnShow();
  const pet = usePet();
  const bonus = useSample((s) => s.lastAdBonus);
  const { watched, reachedLimit, waitMs } = useSnackAd();
  const wait = waitMs();
  // 쉬는 시간이 없으면(진짜 서버) 아무 말도 하지 않는다
  const nextAd = reachedLimit ? '오늘 광고는 다 봤어요. 내일 또 볼 수 있어요' : wait > 0 ? `다음 광고는 ${Math.ceil(wait / 60_000)}분 뒤에 볼 수 있어요` : null;
  const name = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies).petName;
  return (
    <FlowScaffold
      leading="close"
      onLeading={nav.back}
      bottom={
        <View>
          {nextAd ? (
            <Text size="label" color="sub" align="center" keepAll style={{ marginBottom: space.s12 }} testID="next-ad">
              {nextAd}
            </Text>
          ) : null}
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
          {bonus > 0 ? '보너스 상자를 열었어요' : '광고를 다 봤어요'}
        </Text>
        {/* 포인트 없이 먹이만 주는 설정이면 '+0P' 대신 받은 먹이를 크게 보여 준다 */}
        <CountUp value={bonus > 0 ? bonus : adFood} begin={0}>
          {(n) => (
            <Text size="hero" weight="heavy" leading="display" accessibilityRole="header" accessibilityLabel={bonus > 0 ? `${bonus}포인트` : `먹이 ${adFood}개`} style={{ marginVertical: space.s6 }} testID="ad-bonus-points">
              {bonus > 0 ? `+${n}P` : `먹이 +${n}`}
            </Text>
          )}
        </CountUp>
        <Text size="bodyLarge" color="sub" align="center" keepAll>{bonus > 0 ? `${name} 먹이 ${adFood}개도 함께 받았어요` : `${name}에게 바로 줄 수 있어요`}</Text>
        <View style={{ alignSelf: 'stretch', flexDirection: 'row', marginVertical: space.s20, paddingHorizontal: space.s16, paddingVertical: space.s14, borderRadius: radius.tile, backgroundColor: colors.bg }}>
          <Text weight="bold" style={{ flex: 1 }}>
            오늘 본 광고
          </Text>
          <Text weight="bold">{`${watched} / ${adDailyLimit}`}</Text>
        </View>
        {bonus > 0 ? (
        <View style={{ alignSelf: 'stretch' }}>
          <Text size="subtitle" weight="heavy" accessibilityRole="header">
            보너스 확률
          </Text>
          <Text size="caption" color="sub" keepAll style={{ marginTop: space.s4, marginBottom: space.s6 }}>
            2026년 12월 8일 기준이에요. 매주 바뀔 수 있어요.
          </Text>
          <OddsTable rows={adBonusOdds} />
        </View>
        ) : null}
      </View>
    </FlowScaffold>
  );
}

