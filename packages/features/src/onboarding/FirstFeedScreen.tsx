import { useState } from 'react';
import { View } from 'react-native';
import { formatNumber, petGrowFood, speciesInfo } from '@dukbune/core';
import { Bounce, FlowScaffold, Nudge, PetArt, PopIn, PrimaryCta, Text, colors, radius, space } from '@dukbune/ui';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { queryKeys } from '@dukbune/api';
import { useApi } from '../app/api';
import { useRewardHaptic } from '../app/haptics';
import { routes, useNavigator } from '../app/navigation';
import { OnboardingTitle, StepHeader } from './parts';
import { useOnboarding } from './store';

const artSize = 184;
const petArtSize = 136;
const bubbleHeight = 36;

/**
 * 첫 먹이 주기 따라 하기 (3/3). 고른 펫을 서버에 남기고 첫 먹이를 준다.
 * 건너뛰기는 없고, 누르면 바로 반응이 와서 10초 안에 끝난다.
 */
export function FirstFeedScreen() {
  const nav = useNavigator();
  const haptic = useRewardHaptic();
  const api = useApi();
  const qc = useQueryClient();
  const species = useOnboarding((s) => s.species);
  const info = speciesInfo(species);
  const [fed, setFed] = useState(false);
  const feed = useMutation({
    mutationFn: async () => {
      await api.pet.choose(species);
      await api.pet.welcomeFeed();
    },
    onSuccess: () => void qc.invalidateQueries({ queryKey: queryKeys.pet }),
  });

  const onFeed = () => {
    // 화면은 먼저 바뀌고, 저장을 못 했으면 되돌려 다시 누르게 한다 (고른 펫이 남지 않은 채 넘어가지 않게)
    haptic();
    setFed(true);
    feed.mutate(undefined, { onError: () => setFed(false) });
  };

  return (
    <FlowScaffold
      header={<StepHeader step={3} />}
      bottom={
        fed ? (
          <PrimaryCta label={feed.isPending ? '저장하는 중…' : '다음'} testID="first-feed-next" onPress={feed.isPending ? null : () => nav.push(routes.firstPoint)} />
        ) : (
          <Nudge>
            <PrimaryCta label="먹이 주기" testID="first-feed" onPress={onFeed} />
          </Nudge>
        )
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s32 }}>
        <OnboardingTitle title={`${info.petName}에게\n첫 먹이를 줘 볼까요?`} description={`먹이 ${formatNumber(petGrowFood)}개를 먹으면 다 자라고 기프티콘을 받아요`} />
        <View style={{ alignItems: 'center', marginTop: space.s40 }}>
          <View style={{ width: artSize, height: artSize, borderRadius: radius.pill, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center' }}>
            <Bounce trigger={fed}>
              <PetArt species={info.id} variant="face" size={petArtSize} label={info.petName} />
            </Bounce>
          </View>
          <View style={{ minHeight: bubbleHeight, justifyContent: 'center', marginTop: space.s20 }}>
            {fed ? (
              <PopIn>
                <Text size="title4" weight="heavy" color="primaryStrong" align="center" keepAll accessibilityLabel="냠냠! 고마워요" announce="show">
                  {`냠냠! 고마워요 ${info.cry}`}
                </Text>
              </PopIn>
            ) : (
              <Text weight="bold" color={feed.isError ? 'danger' : 'sub'} align="center" keepAll announce={feed.isError ? 'show' : undefined}>
                {feed.isError ? '먹이를 주지 못했어요. 다시 눌러 주세요' : '아래 버튼을 눌러 먹이를 줘요'}
              </Text>
            )}
          </View>
        </View>
      </View>
    </FlowScaffold>
  );
}
