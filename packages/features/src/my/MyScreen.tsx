import { ScrollView, View } from 'react-native';
import { daysTogether, formatNumber, petGrowth, speciesInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { colors, Emoji, HeaderIconButton, isEmojiName, radius, SmallPrimaryButton, space, Tap, Text } from '@dukbune/ui';
import { useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { useTabs } from '../app/tabs';
import { useEarnedPoints, usePet, useWallet } from '../app/server';
import { GroupGap, MenuRow } from './parts';

/**
 * MY 탭. Flutter: my/presentation/my_screen.dart
 * 1차 미니앱: 회원 · 내 포인트 · 내 기록 · 우리 아이들 · 공지사항·고객센터.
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

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.surface }} contentContainerStyle={{ paddingBottom: space.s32 }} testID="my">
      <View style={{ backgroundColor: colors.bg, padding: space.s16, gap: space.s12 }}>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <Text size="headline2" weight="heavy" accessibilityRole="header" style={{ flex: 1 }}>
            MY
          </Text>
          <HeaderIconButton icon="settings" label="설정" onPress={() => nav.push(routes.settings)} />
        </View>

        <View style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, padding: space.s20 }}>
          <View style={{ flexDirection: 'row', alignItems: 'center' }}>
            <View style={{ width: 48, height: 48, borderRadius: radius.pill, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center' }}>
              <Emoji name="duck" size={28} />
            </View>
            <View style={{ marginLeft: space.s12 }}>
              <Text size="title5" weight="heavy">
                덕분 회원
              </Text>
              <Text size="label" color="sub" style={{ marginTop: space.s2 }}>
                {joinedWith}
              </Text>
            </View>
          </View>

          <View style={{ marginTop: space.s20, padding: space.s16, borderRadius: radius.card, backgroundColor: colors.bg, flexDirection: 'row', alignItems: 'center' }}>
            <View style={{ flex: 1 }}>
              <Text size="label" color="sub">
                내 포인트
              </Text>
              <Text size="title2" weight="heavy" style={{ marginTop: space.s2 }} testID="my-points">
                {`${formatNumber(wallet.data?.points ?? 0)}P`}
              </Text>
            </View>
            <SmallPrimaryButton label="포인트 내역" onPress={() => nav.push(routes.points)} />
          </View>

          <View style={{ flexDirection: 'row', marginTop: space.s16 }}>
            {[
              { label: '함께한 날', value: days === null ? '-' : `${days}일` },
              { label: '모은 포인트', value: earned.data === undefined ? '-' : `${formatNumber(earned.data)}P` },
            ].map((c) => (
              <View key={c.label} style={{ flex: 1, alignItems: 'center' }} accessible accessibilityLabel={`${c.label} ${c.value}`}>
                <Text size="subtitle" weight="heavy">
                  {c.value}
                </Text>
                <Text size="caption" color="sub" style={{ marginTop: space.s2 }}>
                  {c.label}
                </Text>
              </View>
            ))}
          </View>
        </View>

        {pet.data ? (
          <Tap
            onPress={() => (tabs ? tabs.select('pet') : nav.push(routes.pet))}
            accessibilityLabel={`우리 아이들, ${info.petName}, 덕분에에서 키우는 ${info.label}, ${growth.stage}단계`}
            style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, padding: space.s20 }}
          >
            <Text size="title5" weight="heavy">
              우리 아이들
            </Text>
            <View style={{ flexDirection: 'row', alignItems: 'center', marginTop: space.s12 }}>
              <View style={{ width: 52, height: 52, borderRadius: radius.tile, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center' }}>
                {isEmojiName(info.body) ? <Emoji name={info.body} size={34} /> : null}
              </View>
              <View style={{ marginLeft: space.s12 }}>
                <Text size="bodyLarge" weight="bold">
                  {info.petName}
                </Text>
                <Text size="caption" color="sub" style={{ marginTop: space.s2 }}>
                  {`덕분에에서 키우는 ${info.label}, ${growth.stage}단계`}
                </Text>
              </View>
            </View>
          </Tap>
        ) : null}
      </View>

      <MenuRow title="공지사항" onPress={() => nav.push(routes.notices)} testID="my-notices" />
      <MenuRow title="고객센터" onPress={() => nav.push(routes.support)} testID="my-support" />
      <GroupGap />
    </ScrollView>
  );
}
