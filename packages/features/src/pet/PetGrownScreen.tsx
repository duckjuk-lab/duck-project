import { View } from 'react-native';
import { formatNumber, josa, petGiftWon, petGrowFood, speciesInfo, type PetSpecies } from '@dukbune/core';
import { EmojiTile, FlowScaffold, PetArt, PopIn, PrimaryCta, Text, TextLink, TitleSub, colors, radius, space } from '@dukbune/ui';
import { useHapticOnShow } from '../app/haptics';
import { routes, useNavigator } from '../app/navigation';
import { usePet } from '../app/server';
import { useGoTab } from '../app/tabs';

const petCircle = 168;
const petFaceSize = 120;
const giftTileSize = 56;
const giftEmojiSize = 32;

/** 펫이 다 자란 순간. 기프티콘은 서버가 보낸다. Flutter: pet/presentation/pet_grown_screen.dart */
export function PetGrownScreen() {
  const nav = useNavigator();
  useHapticOnShow();
  const goTab = useGoTab();
  const pet = usePet();
  const info = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies);
  return (
    <FlowScaffold
      leading="close"
      onLeading={nav.back}
      bottom={
        <View>
          <PrimaryCta label="기프티콘함 보기" onPress={() => nav.push(routes.coupons)} />
          <View style={{ height: space.s4 }} />
          <TextLink label={`${info.petName}에게 돌아가기`} onPress={() => goTab('pet')} />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s40, alignItems: 'center' }}>
        <PopIn>
          <View style={{ width: petCircle, height: petCircle, borderRadius: radius.pill, backgroundColor: colors.primarySoft, alignItems: 'center', justifyContent: 'center' }}>
            <PetArt species={info.id} variant="face" size={petFaceSize} label={info.petName} />
          </View>
        </PopIn>
        <Text size="headline2" weight="heavy" align="center" keepAll accessibilityRole="header" style={{ marginTop: space.s24 }}>{`${josa(info.petName, '가', '이')} 다 자랐어요`}</Text>
        <Text size="bodyLarge" color="sub" align="center" keepAll style={{ marginTop: space.s8, marginBottom: space.s32 }}>{`먹이 ${formatNumber(petGrowFood)}개를 모두 먹었어요. 그동안 고마웠어요!`}</Text>
        <View style={{ alignSelf: 'stretch', flexDirection: 'row', alignItems: 'center', padding: space.cardPad, borderRadius: radius.card, backgroundColor: colors.primaryTint }}>
          <EmojiTile name="wrapped-gift" color="surface" tileSize={giftTileSize} emojiSize={giftEmojiSize} tileRadius={radius.tile} />
          <View style={{ flex: 1, marginLeft: space.s14 }}>
            <TitleSub title={`${formatNumber(petGiftWon)}원 기프티콘`} sub="3영업일 안에 기프티콘함으로 보내 드려요" />
          </View>
        </View>
      </View>
    </FlowScaffold>
  );
}
