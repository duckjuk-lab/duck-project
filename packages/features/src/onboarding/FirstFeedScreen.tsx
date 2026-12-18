import { useState } from 'react';
import { View } from 'react-native';
import { formatNumber, petGrowFood, speciesInfo } from '@dukbune/core';
import { colors, Emoji, FlowScaffold, isEmojiName, PrimaryCta, radius, space, Text } from '@dukbune/ui';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import { queryKeys } from '@dukbune/api';
import { useApi } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { OnboardingTitle, StepHeader } from './parts';
import { useOnboarding } from './store';

const artSize = 184;
const petEmojiSize = 136;
const bubbleHeight = 36;

/**
 * 첫 먹이 주기 따라 하기 (3/3). 고른 펫을 서버에 남기고 첫 먹이를 준다.
 * 건너뛰기는 없고, 누르면 바로 반응이 와서 10초 안에 끝난다.
 */
export function FirstFeedScreen() {
  const nav = useNavigator();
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
    // 화면은 먼저 바뀌고, 서버 저장은 뒤에서 한다 (실패하면 다음 화면에서 다시 맞춘다)
    setFed(true);
    feed.mutate();
  };

  return (
    <FlowScaffold
      header={<StepHeader step={3} />}
      bottom={
        fed ? (
          <PrimaryCta label="다음" testID="first-feed-next" onPress={feed.isPending ? null : () => nav.push(routes.firstPoint)} />
        ) : (
          <PrimaryCta label="먹이 주기" testID="first-feed" onPress={onFeed} />
        )
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s32 }}>
        <OnboardingTitle title={`${info.petName}에게\n첫 먹이를 줘 볼까요?`} description={`먹이 ${formatNumber(petGrowFood)}개를 먹으면 다 자라고 기프티콘을 받아요`} />
        <View style={{ alignItems: 'center', marginTop: space.s40 }}>
          <View style={{ height: bubbleHeight, justifyContent: 'center' }}>
            {fed ? (
              <View style={{ backgroundColor: colors.primaryTint, borderRadius: radius.pill, paddingHorizontal: space.s16, paddingVertical: space.s6 }}>
                <Text size="title4" weight="heavy" color="primaryStrong" accessibilityLiveRegion="polite">
                  {`냠냠! 고마워요 ${info.cry}`}
                </Text>
              </View>
            ) : (
              <Text color="sub">아래 버튼을 눌러 먹이를 줘요</Text>
            )}
          </View>
          <View style={{ width: artSize, height: artSize, borderRadius: radius.art, backgroundColor: colors.bg, alignItems: 'center', justifyContent: 'center', marginTop: space.s12 }}>
            {isEmojiName(info.body) ? <Emoji name={info.body} size={petEmojiSize} label={info.petName} /> : null}
          </View>
        </View>
      </View>
    </FlowScaffold>
  );
}
