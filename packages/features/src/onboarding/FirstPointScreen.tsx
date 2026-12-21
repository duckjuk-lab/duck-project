import { View } from 'react-native';
import { attendanceFood, attendancePoints, josa, speciesInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { DuckFootStamp, FlowScaffold, MascotBubble, PetArt, PrimaryCta, Text, colors, radius, showToast, space } from '@dukbune/ui';
import { HeaderSpace } from './parts';
import { useSaveOnboarding } from '../app/server';
import { routes, useNavigator } from '../app/navigation';
import { useOnboarding } from './store';

const petBoxWidth = 200;
const petBoxHeight = 176;
const badgeStampSize = 22;

const petArtSize = 168;

/**
 * 첫 포인트 안내. '시작하기'를 누르면 약관 동의·출생연도·함께 사는 아이를 서버에 남기고 첫 출석을 한다
 * (약관 동의가 남아야 온보딩을 마친 회원이 된다).
 * 기기 알림을 쓸 수 있는 앱이면 알림을 묻고, 아니면 바로 홈으로 간다.
 */
export function FirstPointScreen() {
  const nav = useNavigator();
  const { capabilities } = usePlatform();
  const s = useOnboarding();
  const info = speciesInfo(s.species);
  const save = useSaveOnboarding();

  const start = () =>
    save.mutate(
      { agreed: s.agreed, birthYear: s.birthYear, guardian: s.guardian, realPetName: s.realPetName },
      {
        onSuccess: () => {
          if (capabilities.localNotifications) {
            nav.push(routes.notifyAsk);
          } else {
            s.reset();
            nav.reset(routes.root);
          }
        },
        onError: () => showToast('저장하지 못했어요. 잠시 뒤 다시 눌러 주세요'),
      },
    );

  return (
    <FlowScaffold header={<HeaderSpace />} bottom={<PrimaryCta label="시작하기" testID="first-point-start" onPress={save.isPending ? null : start} />}>
      <View style={{ alignItems: 'center', paddingHorizontal: space.s20 }}>
        <View style={{ width: petBoxWidth, height: petBoxHeight, borderRadius: radius.artLg, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center' }}>
          <PetArt species={info.id} variant="face" size={petArtSize} label={info.petName} />
        </View>
        <View style={{ flexDirection: 'row', alignItems: 'center', marginTop: space.s28 }}>
          <View style={{ transform: [{ rotate: '-10deg' }], marginRight: space.s6 }}>
            <DuckFootStamp size={badgeStampSize} />
          </View>
          <Text size="bodyLarge" weight="bold" color="primaryStrong">
            첫 출석 완료
          </Text>
        </View>
        <Text size="display2" weight="heavy" accessibilityRole="header" leading="tight" align="center" style={{ marginTop: space.s10 }}>
          {`${josa(info.petName, '를', '을')} 만났어요\n${attendancePoints}P를 드릴게요`}
        </Text>
        <Text size="bodyLarge" color="sub" align="center" keepAll style={{ marginTop: space.s10, marginBottom: space.s28 }}>
          {`내일도 오면 먹이 ${attendanceFood}개와 ${attendancePoints}P를 또 받아요`}
        </Text>
        <MascotBubble message="매일 같이 키워요, 꽥!" bubbleColor="bg" />
      </View>
    </FlowScaffold>
  );
}
