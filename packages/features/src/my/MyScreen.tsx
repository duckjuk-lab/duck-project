import { ScrollView, View } from 'react-native';
import { daysTogether, formatNumber, josa, petGrowth, speciesInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { Announce, Art, Card, colors, HeaderIconButton, Icon, PetArt, radius, SmallPrimaryButton, space, Tap, TapOrView, Text, TitleSub } from '@dukbune/ui';
import { useClock } from '../app/api';
import { loadOf } from '../app/load';
import { routes, useNavigator } from '../app/navigation';
import { useTabs } from '../app/tabs';
import { useEarnedPoints, usePet, useWallet } from '../app/server';
import { MenuRow } from './parts';

const profileSize = 64;
const profileArtSize = 44;

/**
 * MY 탭. Flutter: my/presentation/my_screen.dart
 * 1차 미니앱: 내 펫 프로필 · 내 포인트 · 공지사항·고객센터.
 * 빠진 것: 기프티콘함·교환하기(교환 플래그 뒤), 배지·도감(2차), 우리 아이 등록 카드(2차), 알림 설정(기기 알림을 쓰는 앱만)
 */
export function MyScreen() {
  const nav = useNavigator();
  const tabs = useTabs();
  const clock = useClock();
  const now = clock();
  const { capabilities } = usePlatform();
  const wallet = useWallet();
  const pet = usePet();
  const earned = useEarnedPoints();
  const info = speciesInfo((pet.data?.species as 'dog' | 'cat' | 'duck' | undefined) ?? 'dog');
  const growth = petGrowth(pet.data?.totalFed ?? 0);
  const joinedWith = capabilities.signInMethods.includes('toss') ? '토스로 시작했어요' : '로그인했어요';
  const days = pet.data ? daysTogether(pet.data.adoptedAt, now) : null;

  const openPet = () => (tabs ? tabs.select('pet') : nav.push(routes.pet));
  const points = wallet.data ? `${formatNumber(wallet.data.points)}P` : '-';
  // 설정·고객센터는 연결이 안 돼도 열 수 있어야 해서 화면을 막지 않고 카드로 알린다
  const load = loadOf(pet, wallet);

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.bg }} contentContainerStyle={{ padding: space.s16, paddingBottom: space.s24, gap: space.s12 }} testID="my">
      <View style={{ flexDirection: 'row', alignItems: 'center' }}>
        <Text size="headline" weight="bold" accessibilityRole="header" style={{ flex: 1 }}>
          MY
        </Text>
        <HeaderIconButton icon="settings" label="설정" onPress={() => nav.push(routes.settings)} />
      </View>

      {load.state === 'error' ? (
        <Card style={{ flexDirection: 'row', alignItems: 'center' }} testID="my-load-error">
          <Announce text="잠시 연결이 안 돼요. 포인트와 펫은 그대로 있어요" />
          <View style={{ flex: 1, marginRight: space.s12 }}>
            <TitleSub title="잠시 연결이 안 돼요" sub="포인트와 펫은 그대로 있어요" />
          </View>
          <SmallPrimaryButton label="다시 시도" onPress={load.retry} />
        </Card>
      ) : null}

      {/* 프로필: 함께 키우는 펫이 얼굴이 된다 */}
      <TapOrView
        onPress={pet.data ? openPet : undefined}
        testID="my-profile"
        accessibilityLabel={pet.data ? `${info.petName}, ${info.label} ${growth.stage}단계, 함께한 지 ${days}일, ${info.petName} 방으로` : '덕분 회원'}
        style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, padding: space.cardPad }}
      >
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <View style={{ width: profileSize, height: profileSize, borderRadius: radius.pill, backgroundColor: colors.primarySoft, alignItems: 'center', justifyContent: 'center' }}>
            {pet.data ? <PetArt species={info.id} variant="face" size={profileArtSize} /> : <Art name="deogi" size={profileArtSize} />}
          </View>
          <View style={{ marginLeft: space.s16, flex: 1 }}>
            <Text size="subtitle" weight="bold">
              {pet.data ? `${josa(info.petName, '와', '과')} 함께한 지 ${days}일` : '덕분 회원'}
            </Text>
            <Text size="label" color="sub" style={{ marginTop: space.s4 }}>
              {pet.data ? `${info.label} ${growth.stage}단계 · ${joinedWith}` : joinedWith}
            </Text>
          </View>
          {pet.data ? <Icon name="chevronRight" size="sm" color="chevron" /> : null}
        </View>
      </TapOrView>

      <Card style={{ paddingVertical: space.s10 }}>
        <Tap onPress={() => nav.push(routes.points)} testID="my-points-row" accessibilityLabel={`내 포인트 ${wallet.data ? points : '불러오지 못함'}, 포인트 내역 보기`}>
          <View style={{ flexDirection: 'row', alignItems: 'center', minHeight: 56 }}>
            <Art name="coin" size={28} />
            <View style={{ marginLeft: space.s12, flex: 1 }}>
              <TitleSub title="내 포인트" sub={`지금까지 모은 포인트 ${earned.data === undefined ? '-' : `${formatNumber(earned.data)}P`}`} />
            </View>
            <Text size="title" weight="bold" style={{ marginRight: space.s4 }} testID="my-points">
              {points}
            </Text>
            <Icon name="chevronRight" size="sm" color="chevron" />
          </View>
        </Tap>
      </Card>

      <Card style={{ paddingVertical: space.s6 }}>
        <MenuRow art="megaphone" title="공지사항" onPress={() => nav.push(routes.notices)} testID="my-notices" />
        <MenuRow art="chat" title="고객센터" onPress={() => nav.push(routes.support)} testID="my-support" />
      </Card>
    </ScrollView>
  );
}
