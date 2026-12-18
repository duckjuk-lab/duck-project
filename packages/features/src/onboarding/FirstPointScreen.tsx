import { View } from 'react-native';
import { attendanceFood, attendancePoints, josa, speciesInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { colors, Emoji, FlowHeader, FlowScaffold, isEmojiName, MascotBubble, PrimaryCta, radius, space, Text } from '@dukbune/ui';
import { useSaveOnboarding } from '../app/server';
import { routes, useNavigator } from '../app/navigation';
import { useOnboarding } from './store';

const artWidth = 200;
const artHeight = 176;
const petEmojiSize = 168;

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
      },
    );

  return (
    <FlowScaffold
      header={<FlowHeader leading="none" />}
      bottom={
        <View>
          {save.isError ? (
            <Text size="label" color="danger" align="center" style={{ marginBottom: space.s8 }} accessibilityLiveRegion="polite">
              저장하지 못했어요. 잠시 뒤 다시 눌러 주세요
            </Text>
          ) : null}
          <PrimaryCta label="시작하기" testID="first-point-start" onPress={save.isPending ? null : start} />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s12, alignItems: 'center' }}>
        <View style={{ width: artWidth, height: artHeight, borderRadius: radius.artLg, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center' }}>
          {isEmojiName(info.body) ? <Emoji name={info.body} size={petEmojiSize} label={info.petName} /> : null}
        </View>
        <Text size="bodyLarge" weight="bold" color="primaryStrong" style={{ marginTop: space.s24 }}>
          첫 출석 완료
        </Text>
        <Text size="display2" weight="heavy" leading="tight" align="center" style={{ marginTop: space.s8 }}>
          {`${josa(info.petName, '를', '을')} 만났어요\n${attendancePoints}P를 드릴게요`}
        </Text>
        <Text size="bodyLarge" color="sub" align="center" keepAll style={{ marginTop: space.s12 }}>
          {`내일도 오면 먹이 ${attendanceFood}개와 ${attendancePoints}P를 또 받아요`}
        </Text>
        <View style={{ marginTop: space.s32 }}>
          <MascotBubble message="매일 같이 키워요, 꽥!" bubbleColor="bg" />
        </View>
      </View>
    </FlowScaffold>
  );
}
