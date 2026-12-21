import type { ReactNode } from 'react';
import { ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { daysTogether, expiringPoints, formatNumber, formatPoint, isExpiringSoon, notificationSummary, petGrowth, speciesInfo, type PetSpecies } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { AdBannerSlot, Announce, Badge, FitBox, Circle, CountUp, DashedBox, DividedRow, HeaderIconButton, Icon, PetArt, SmallPrimaryButton, Tap, Text, TitleSub, colors, radius, size, space, stroke, type IconName } from '@dukbune/ui';
import { useClock } from '../app/api';
import { loadOf } from '../app/load';
import { routes, useNavigator, type AppRoute } from '../app/navigation';
import { useEarnedPoints, usePet, useWallet } from '../app/server';
import { useGoTab } from '../app/tabs';
import { useSample } from '../sample/store';
import { expiringWindowDays } from '../rewards/PointsScreen';
import { useMyGifts } from '../redemption/useMyGifts';
import { usePushPrefs, visiblePushCount } from '../settings/NotificationSettingsScreen';

const headerHeight = 64;
const avatarCircle = 64;
const avatarFaceSize = 42;
/** 묶음 사이 회색 띠 */
const sectionBand = 10;
const alertDot = 8;
const alertDotTop = -2;
const alertDotRight = -4;
const petCircle = 52;
const petFaceSize = 46;

/** MY 탭. Flutter: my/presentation/my_screen.dart */
export function MyScreen() {
  const nav = useNavigator();
  const now = useClock()();
  const { capabilities } = usePlatform();
  const wallet = useWallet();
  const pet = usePet();
  const account = useSample((s) => s.account);
  const { coupons, received } = useMyGifts();
  const { prefs } = usePushPrefs();
  const species = (pet.data?.species ?? 'dog') as PetSpecies;
  const joined = account ? { kakao: '카카오로 가입했어요', google: '구글로 가입했어요' }[account.provider] : capabilities.signInMethods.includes('toss') ? '토스로 시작했어요' : '로그인했어요';
  const name = account?.name ?? '덕분 회원';
  const points = wallet.data?.points;
  const expiring = wallet.data ? expiringPoints({ balance: wallet.data.points, history: wallet.data.history, now, windowDays: expiringWindowDays }) : null;
  const expiringCoupons = coupons.filter((c) => isExpiringSoon(c, now)).length;
  // 설정·고객센터는 연결이 안 돼도 열 수 있어야 해서 화면을 막지 않고 카드로 알린다
  const load = loadOf(pet, wallet);

  return (
    <SafeAreaView edges={['top']} style={{ flex: 1, backgroundColor: colors.surface }} testID="my">
      <View style={{ height: headerHeight, alignItems: 'center', justifyContent: 'center', borderBottomWidth: stroke.line, borderBottomColor: colors.line }}>
        <Text size="title3" weight="heavy" accessibilityRole="header" compact>
          MY
        </Text>
        <View style={{ position: 'absolute', right: space.s12 }}>
          <HeaderIconButton icon="settings" label="설정" onPress={() => nav.push(routes.settings)} />
        </View>
      </View>
      <ScrollView style={{ flex: 1 }} contentContainerStyle={{ paddingTop: space.s24, paddingBottom: space.s40, gap: space.s24 }}>
        {load.state === 'error' ? (
          <Padded>
            <View style={{ flexDirection: 'row', alignItems: 'center', padding: space.s16, borderRadius: radius.card, backgroundColor: colors.bg }} testID="my-load-error">
              <Announce text="잠시 연결이 안 돼요. 포인트와 펫은 그대로 있어요" />
              <View style={{ flex: 1, marginRight: space.s12 }}>
                <TitleSub title="잠시 연결이 안 돼요" sub="포인트와 펫은 그대로 있어요" />
              </View>
              <SmallPrimaryButton label="다시 시도" onPress={load.retry} />
            </View>
          </Padded>
        ) : null}
        <Padded>
          <View accessible accessibilityLabel={`${name}, ${joined}`} testID="my-profile" style={{ flexDirection: 'row', alignItems: 'center', marginBottom: space.s20 }}>
            <Circle diameter={avatarCircle} color="primarySoft">
              <PetArt species={species} variant="face" size={avatarFaceSize} />
            </Circle>
            <View style={{ flex: 1, marginLeft: space.s16 }}>
              <TitleSub title={name} sub={joined} titleSize="title3" titleWeight="heavy" subSize="body" />
            </View>
          </View>
          <View style={{ flexDirection: 'row', alignItems: 'center', padding: space.cardPad, borderRadius: radius.cardLg, backgroundColor: colors.bg }}>
            <View style={{ flex: 1, marginRight: space.s8 }} accessible accessibilityLabel={`내 포인트 ${points === undefined ? '불러오는 중' : `${formatNumber(points)}포인트`}`}>
              <Text weight="semibold" color="sub">
                내 포인트
              </Text>
              <CountUp value={points ?? 0}>
                {(n) => (
                  <View style={{ marginTop: space.s2 }}>
                    <FitBox always>
                      <Text size="display2" weight="heavy" testID="my-points">
                        {points === undefined ? '-' : formatPoint(n)}
                      </Text>
                    </FitBox>
                  </View>
                )}
              </CountUp>
              {expiring ? (
                <Text size="caption" color="sub" keepAll style={{ marginTop: space.s4 }}>{`${formatPoint(expiring.points)}는 ${expiring.on.getMonth() + 1}월 ${expiring.on.getDate()}일에 사라져요`}</Text>
              ) : null}
            </View>
            <SmallPrimaryButton label="교환하기" height={size.buttonMd} borderRadius={radius.button} fontSize="bodyLarge" paddingHorizontal={space.s18} onPress={() => nav.push(routes.products)} testID="open-products" />
          </View>
        </Padded>
        <Padded>
          <MyRecord days={pet.data ? daysTogether(pet.data.adoptedAt, now) : null} coupons={received} />
        </Padded>
        <View style={{ flexDirection: 'row', paddingTop: space.s20, paddingBottom: space.s24, borderTopWidth: sectionBand, borderBottomWidth: sectionBand, borderColor: colors.bg }}>
          <QuickLink icon="ticket" label="기프티콘함" onPress={() => nav.push(routes.coupons)} alert={expiringCoupons > 0 ? `곧 만료 ${expiringCoupons}개` : undefined} />
          <QuickLink icon="calendarCheck" label="포인트 내역" onPress={() => nav.push(routes.points)} />
        </View>
        <Padded>
          <Pets species={species} stage={petGrowth(pet.data?.totalFed ?? 0).stage} known={!!pet.data} />
        </Padded>
        <Padded>
          {capabilities.localNotifications ? <MenuItem icon="bell" label="알림 설정" value={prefs ? notificationSummary(visiblePushCount(prefs)) : ''} route={routes.notificationSettings} /> : null}
          <MenuItem icon="notice" label="공지사항" route={routes.notices} />
          <MenuItem icon="person" label="고객센터" route={routes.support} last />
        </Padded>
        <AdBannerSlot />
      </ScrollView>
    </SafeAreaView>
  );
}

const Padded = ({ children }: { children: ReactNode }) => <View style={{ paddingHorizontal: space.s20 }}>{children}</View>;

/** 나의 기록: 함께한 날 · 받은 기프티콘 · 모은 포인트 (확정안 3-6) */
function MyRecord({ days, coupons }: { days: number | null; coupons: number | null }) {
  const earned = useEarnedPoints().data;
  const cells = [
    { label: '함께한 날', value: days === null ? '-' : `${formatNumber(days)}일` },
    { label: '받은 기프티콘', value: coupons === null ? '-' : `${coupons}개` },
    { label: '모은 포인트', value: earned === undefined ? '-' : formatPoint(earned) },
  ];
  return (
    <View testID="my-record" style={{ flexDirection: 'row', marginTop: -space.s12, paddingVertical: space.s14, paddingHorizontal: space.s6, borderRadius: radius.tile, borderWidth: stroke.line, borderColor: colors.line }}>
      {cells.map((c) => (
        <View key={c.label} accessible accessibilityLabel={`${c.label} ${c.value}`} style={{ flex: 1, alignItems: 'center', paddingHorizontal: space.s2 }}>
          <Text size="subtitle" weight="heavy" align="center">
            {c.value}
          </Text>
          <Text size="caption" color="sub" align="center" keepAll style={{ marginTop: space.s2 }}>
            {c.label}
          </Text>
        </View>
      ))}
    </View>
  );
}

function QuickLink({ icon, label, onPress, alert }: { icon: IconName; label: string; onPress: () => void; alert?: string }) {
  return (
    <Tap onPress={onPress} accessibilityLabel={alert ? `${label}, ${alert}` : label} testID={`my-${icon}`} style={{ flex: 1, paddingVertical: space.s4, alignItems: 'center', justifyContent: 'center' }}>
      <View>
        <Icon name={icon} size="xxl" strokeWidth="light" />
        {alert ? <View style={{ position: 'absolute', top: alertDotTop, right: alertDotRight, width: alertDot, height: alertDot, borderRadius: radius.pill, backgroundColor: colors.danger }} /> : null}
      </View>
      <Text weight="bold" style={{ marginTop: space.s8 }}>
        {label}
      </Text>
      {alert ? (
        <Text size="caption" weight="bold" color="wrongText">
          {alert}
        </Text>
      ) : null}
    </Tap>
  );
}

function Pets({ species, stage, known }: { species: PetSpecies; stage: number; known: boolean }) {
  const goTab = useGoTab();
  const info = speciesInfo(species);
  return (
    <View>
      <Text size="title4" weight="heavy" accessibilityRole="header" style={{ marginBottom: space.s14 }}>
        우리 아이들
      </Text>
      {known ? (
        <Tap onPress={() => goTab('pet')} testID="my-pet" accessibilityLabel={`${info.petName}, 덕분에에서 키우는 ${info.label}, ${stage}단계`} style={{ flexDirection: 'row', alignItems: 'center', padding: space.s14, borderRadius: radius.card, backgroundColor: colors.bg, marginBottom: space.s10 }}>
          <Circle diameter={petCircle} color="primarySoft">
            <PetArt species={species} variant="face" size={petFaceSize} />
          </Circle>
          <View style={{ flex: 1, marginLeft: space.s14 }}>
            <TitleSub title={info.petName} sub={`덕분에에서 키우는 ${info.label}, ${stage}단계`} titleWeight="heavy" gap={0} />
          </View>
          <Icon name="chevronRight" size="sm" color="sub" />
        </Tap>
      ) : null}
      <View accessible accessibilityLabel="함께 사는 반려동물 등록하고 맞춤 상품 받기, 준비 중">
        <DashedBox>
          <View style={{ minHeight: size.listRow, paddingHorizontal: space.s18, flexDirection: 'row', alignItems: 'center' }}>
            <Icon name="plus" size="md" color="placeholder" />
            <Text weight="semibold" color="sub" keepAll style={{ flex: 1, marginLeft: space.s8 }}>
              함께 사는 반려동물 등록하고 맞춤 상품 받기
            </Text>
            <View style={{ alignSelf: 'center', marginLeft: space.s8 }}>
              <Badge label="준비 중" />
            </View>
          </View>
        </DashedBox>
      </View>
    </View>
  );
}

function MenuItem({ icon, label, value, route, last }: { icon: IconName; label: string; value?: string; route: AppRoute; last?: boolean }) {
  const nav = useNavigator();
  return (
    <DividedRow onPress={() => nav.push(route)} showDivider={!last} accessibilityLabel={value ? `${label}, ${value}` : label}>
      <View style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s4 }}>
        <Icon name={icon} strokeWidth="light" />
        <Text size="subtitle" style={{ flex: 1, marginLeft: space.s16 }}>
          {label}
        </Text>
        {value ? (
          <Text size="label" color="sub">
            {value}
          </Text>
        ) : null}
      </View>
    </DividedRow>
  );
}
