import { useState } from 'react';
import { View } from 'react-native';
import { daysTogether, foodPerStage, formatNumber, josa, petGiftWon, petGrowth, petStageNames, petStages, speciesInfo, type PetSpecies } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { FlowScaffold, PetArt, PopIn, PrimaryCta, SubtleButton, Text, colors, radius, space } from '@dukbune/ui';
import { useClock } from '../app/api';
import { useHapticOnShow } from '../app/haptics';
import { useNavigator } from '../app/navigation';
import { usePet } from '../app/server';
import { useAskReview } from '../rewards/RewardParts';

const petCircle = 136;
const petFaceSize = 96;

/** 성장 단계가 오른 순간. 마지막 단계는 PetGrownScreen 이 맡는다. Flutter: pet/presentation/pet_stage_up_screen.dart */
export function PetStageUpScreen() {
  const nav = useNavigator();
  useHapticOnShow();
  const platform = usePlatform();
  const now = useClock()();
  const review = useAskReview();
  const pet = usePet();
  const [sharing, setSharing] = useState(false);
  const info = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies);
  const growth = petGrowth(pet.data?.totalFed ?? 0);
  const days = pet.data ? daysTogether(pet.data.adoptedAt, now) : null;
  const next = growth.stage < petStages ? petStageNames[growth.stage] : null;
  const title = `${josa(info.petName, '가', '이')} ${josa(growth.stageName, '가', '이')} 됐어요!`;
  const ate = `먹이 ${formatNumber(foodPerStage)}개를 다 먹었어요.`;

  const share = async () => {
    setSharing(true);
    // 사진 만들기는 기기 연동 뒤에. 지금은 글로 공유한다
    await platform.share.invite({ message: `${title} ${days === null ? '' : `함께한 지 ${days}일, `}덕분에에서 같이 펫 키워요.` }).catch(() => undefined);
    setSharing(false);
  };
  const close = () => (growth.stage >= 2 ? review.ask(nav.back) : nav.back());

  return (
    <FlowScaffold
      leading="close"
      onLeading={close}
      bottom={
        <View>
          <PrimaryCta label="사진 공유하기" onPress={sharing ? null : () => void share()} />
          <View style={{ height: space.s10 }} />
          <SubtleButton label="계속하기" onPress={close} />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s24 }}>
        <View style={{ alignItems: 'center', paddingHorizontal: space.s20, paddingTop: space.s28, paddingBottom: space.s20, borderRadius: radius.cardLg, backgroundColor: colors.primaryTint }}>
          <PopIn>
            <View style={{ width: petCircle, height: petCircle, borderRadius: radius.pill, backgroundColor: colors.surface, alignItems: 'center', justifyContent: 'center' }}>
              <PetArt species={info.id} variant="face" size={petFaceSize} label={info.petName} />
            </View>
          </PopIn>
          <Text size="label" weight="heavy" color="primaryStrong" style={{ marginTop: space.s20 }}>
            {days === null ? `${growth.stage}단계` : `${growth.stage}단계 · 함께한 지 ${days}일`}
          </Text>
          <Text size="headline2" weight="heavy" leading="tight" align="center" keepAll accessibilityRole="header" style={{ marginTop: space.s4, marginBottom: space.s16 }}>
            {title}
          </Text>
          <Text size="caption" weight="semibold" color="sub" align="center">
            덕분에 · 1P = 1원, 펫 키우면 기프티콘
          </Text>
        </View>
        <Text size="bodyLarge" color="sub" align="center" keepAll style={{ marginTop: space.s20, marginBottom: space.s6 }}>
          {next ? `${ate} 다음은 ${next}!` : `${ate} ${formatNumber(growth.foodToGrow)}개만 더 먹으면 다 자라요!`}
        </Text>
        <Text weight="bold" color="primaryStrong" align="center">{`다 자라면 ${formatNumber(petGiftWon)}원 기프티콘`}</Text>
      </View>
      {review.sheet}
    </FlowScaffold>
  );
}
