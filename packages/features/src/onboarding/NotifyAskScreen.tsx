import { useState } from 'react';
import { View } from 'react-native';
import { josa, speciesInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { FlowScaffold, Icon, PrimaryCta, SubtleButton, colors, radius, space } from '@dukbune/ui';
import { routes, useNavigator } from '../app/navigation';
import { HeaderSpace, OnboardingTitle } from './parts';
import { useOnboarding } from './store';

const artSize = 160;
const bellSize = 72;

/**
 * 알림 허용 안내 (온보딩 마지막, 기기 알림을 쓸 수 있는 앱에서만).
 * 시스템 창을 띄우기 전에 왜 필요한지 먼저 말하고, 거절해도 다시 묻지 않는다.
 */
export function NotifyAskScreen() {
  const nav = useNavigator();
  const platform = usePlatform();
  const { species, reset } = useOnboarding();
  const [asking, setAsking] = useState(false);
  const petName = speciesInfo(species).petName;

  const finish = async (ask: boolean) => {
    if (ask) {
      setAsking(true);
      await platform.notify.requestPermission().catch(() => false);
    }
    reset();
    nav.reset(routes.root);
  };

  return (
    <FlowScaffold
      header={<HeaderSpace />}
      bottom={
        <View>
          <PrimaryCta label="알림 받기" onPress={asking ? null : () => void finish(true)} />
          <View style={{ height: space.s10 }} />
          <SubtleButton label="나중에 할게요" onPress={() => void finish(false)} />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20 }}>
        <View style={{ alignSelf: 'center', width: artSize, height: artSize, borderRadius: radius.pill, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center', marginBottom: space.s32 }}>
          <Icon name="bell" size={bellSize} color="primaryStrong" />
        </View>
        <OnboardingTitle
          title={'밥 시간에\n알려 드릴까요?'}
          description={`아침·저녁 밥 시간에 ${josa(petName, '가', '이')} 기다린다고 알려 드려요. 알림은 하루 3번을 넘지 않아요.`}
        />
      </View>
    </FlowScaffold>
  );
}
