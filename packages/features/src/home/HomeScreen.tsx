import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { adDailyLimit, adFood, daysToAttendanceGift, formatNumber, hungerAt, hungerLabels, mealStatusLabel, mealsFedToday, nextAttendanceDay, quizDone, speciesInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import {
  colors,
  Emoji,
  Icon,
  HeaderIconButton,
  isEmojiName,
  MascotBubble,
  MissionRow,
  PetNewsBubble,
  radius,
  RingProgress,
  size,
  SmallPrimaryButton,
  space,
  Tap,
  Text,
  TitleSub,
} from '@dukbune/ui';
import { useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { useTabs } from '../app/tabs';
import { useQuiz } from '../app/quiz';
import { adMissMessage, useAdAvailable, useAdUsed, useAttendance, usePet, useWallet, useWatchAd } from '../app/server';
import { useAttendanceFlow } from '../benefit/useAttendanceFlow';
import { usePetNews, useToday } from '../app/today';
import { TodayCard } from './TodayCard';
import { mascotBubble } from './bubble';
import { useFeedBatch } from './useFeedBatch';

import { snackAdPlacement as homePlacement } from '../app/server';
const petRowHeight = 250;
/** 펫 카드가 이 폭보다 좁으면 펫 그림을 줄인다 */
const petTileNarrowWidth = 170;
const giftEmojiSize = 30;

/**
 * 홈 (시안 Main). Flutter: features/home/presentation/home_screen.dart
 * 1차 미니앱 범위: 더기 말풍선 · 펫 카드 · 포인트 카드 · 펫 오늘 소식 · 오늘 할 일(미션 상자·오늘 상자) · 오늘 간식 카드.
 * 아직 안 옮긴 것: 룰렛, 목표 상품·인기 기프티콘(교환 플래그 뒤), 미션을 한 순간 뜨는 "상자가 도착했어요" 시트.
 */
export function HomeScreen() {
  const clock = useClock();
  const { capabilities } = usePlatform();
  const attendance = useAttendance();
  const wallet = useWallet();
  const pet = usePet();
  const nav = useNavigator();
  const tabs = useTabs();
  const attendFlow = useAttendanceFlow();
  const quiz = useQuiz('daily');
  const quizFinished = quizDone(quiz.state);
  const watchAd = useWatchAd(homePlacement);
  const adsWatched = useAdUsed(homePlacement);
  const adsAvailable = useAdAvailable(homePlacement);
  const food = wallet.data?.food ?? 0;
  const feeder = useFeedBatch(food);
  const [notice, setNotice] = useState<string | null>(null);
  const today = useToday();
  const petNews = usePetNews(today);
  // 좁은 기기(카드 폭 170 미만)에서는 펫 그림이 글자를 덮지 않게 줄인다
  const [narrow, setNarrow] = useState(false);

  const attend = attendFlow.start;
  const showAd = () =>
    watchAd.mutate(undefined, {
      onSuccess: (r) => setNotice(r.kind === 'rewarded' ? `먹이 ${r.food}개를 받았어요` : adMissMessage(r.reason)),
      onError: () => setNotice('지금은 광고를 볼 수 없어요. 잠시 뒤 다시 해 주세요'),
    });
  const feed = () => {
    if (!feeder.feedOnce()) setNotice(adsAvailable ? `먹이가 없어요. 광고 하나 보면 먹이 ${adFood}개가 생겨요` : '먹이가 없어요. 출석하고 퀴즈를 맞히면 생겨요');
  };

  const bubble = mascotBubble({ attendedToday: attendance.state.attendedToday, adsWatched, adCap: adDailyLimit, quizDone: quizFinished, adsAvailable });
  const onBubble = { attend, watchAd: showAd, quiz: () => nav.push(routes.quiz), feed }[bubble.action];

  const now = clock();
  const info = speciesInfo((pet.data?.species as 'dog' | 'cat' | 'duck' | undefined) ?? 'dog');
  const lastFedAt = feeder.pending > 0 ? now : (pet.data?.lastFedAt ?? null);
  const adDone = adsWatched >= adDailyLimit;
  const daysToGift = daysToAttendanceGift(attendance.state);

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.surface }} testID="home">
      <View style={{ backgroundColor: colors.bg, paddingHorizontal: space.s16, paddingTop: space.s18, paddingBottom: space.s24 }}>
        <View style={{ flexDirection: 'row', alignItems: 'flex-start' }}>
          <Tap onPress={onBubble} accessibilityLabel={bubble.message} style={{ flexShrink: 1 }}>
            <MascotBubble message={bubble.message} />
          </Tap>
          <View style={{ flex: 1 }} />
          <HeaderIconButton icon="bell" label="알림함" onPress={() => nav.push(routes.inbox)} />
        </View>

        <View style={{ flexDirection: 'row', gap: space.s12, height: petRowHeight, marginTop: space.s16 }}>
          {/* 펫 카드 */}
          <Tap
            onPress={() => (tabs ? tabs.select('pet') : nav.push(routes.pet))}
            accessibilityLabel={`${info.petName} 방으로`}
            testID="home-pet"
            style={{ flex: 1, height: '100%', backgroundColor: colors.primary, borderRadius: radius.cardLg, overflow: 'hidden' }}
          >
            <View style={{ flex: 1 }} onLayout={(e) => setNarrow(e.nativeEvent.layout.width < petTileNarrowWidth)}>
            <PetArt emoji={info.body} narrow={narrow} label={info.petName} />
            <View style={{ paddingHorizontal: space.s20, paddingTop: space.s22 }}>
              <Text size="label" weight="bold" color="onPrimarySub">
                {info.petName}
              </Text>
              <Text size="headline1" weight="heavy" color="onPrimary" style={{ marginTop: space.s2 }} accessibilityLiveRegion="polite">
                {feeder.pending > 0 ? '냠냠!' : hungerLabels[hungerAt(lastFedAt, now)]}
              </Text>
              <Text size="label" weight="semibold" color="onPrimarySub" style={{ marginTop: space.s4 }}>
                {mealStatusLabel(mealsFedToday(wallet.data?.feedTimesToday ?? [], now), now)}
              </Text>
            </View>
            <View style={{ position: 'absolute', left: space.s16, right: space.s16, bottom: space.s16 }}>
              <Tap
                onPress={feed}
                testID="home-feed"
                accessibilityLabel={`먹이 주기, 먹이 ${formatNumber(Math.max(0, food - feeder.pending))}개 있어요`}
                style={{ height: size.buttonSm, borderRadius: radius.button, backgroundColor: colors.surface, alignItems: 'center', justifyContent: 'center' }}
              >
                <Text size="bodyLarge" weight="heavy" color="primaryStrong">
                  먹이 주기
                </Text>
              </Tap>
            </View>
            </View>
          </Tap>

          {/* 포인트 카드 */}
          <Tap
            onPress={() => nav.push(routes.points)}
            accessibilityLabel={`내 포인트 ${formatNumber(wallet.data?.points ?? 0)}P, 포인트 내역 보기`}
            testID="home-points-card"
            style={{ flex: 1, height: '100%', backgroundColor: colors.surface, borderRadius: radius.cardLg, padding: space.cardPad }}
          >
            <Text weight="bold" color="sub" numberOfLines={1}>
              내 포인트
            </Text>
            <Text size="display2" weight="heavy" numberOfLines={1} adjustsFontSizeToFit style={{ marginTop: space.s4 }} testID="home-points">
              {`${formatNumber(wallet.data?.points ?? 0)}P`}
            </Text>
            <Text size="label" weight="bold" color="successText" numberOfLines={1} style={{ marginTop: space.s4 }}>
              {`오늘 +${formatNumber(wallet.data?.pointsToday ?? 0)}P`}
            </Text>
            <View style={{ flex: 1 }} />
            <View style={{ padding: space.s10, backgroundColor: colors.bg, borderRadius: radius.button, flexDirection: 'row', alignItems: 'center' }}>
              <Emoji name="wrapped-gift" size={giftEmojiSize} />
              <View style={{ marginLeft: space.s8, flexShrink: 1 }}>
                <Text size="caption" weight="heavy">
                  선물 상자까지
                </Text>
                <Text size="caption" color="sub">
                  {daysToGift <= 0 ? '오늘 받을 수 있어요' : `${daysToGift}일 남았어요`}
                </Text>
              </View>
            </View>
          </Tap>
        </View>

        {petNews ? (
          <Tap onPress={() => (tabs ? tabs.select('pet') : nav.push(routes.pet))} accessibilityLabel={`${info.petName}의 오늘 소식: ${petNews}`} style={{ marginTop: space.s12 }}>
            <PetNewsBubble face={info.face} line={petNews} petName={info.petName} />
          </Tap>
        ) : null}

        {attendFlow.error ? (
          <Text size="label" color="danger" style={{ marginTop: space.s12 }} accessibilityLiveRegion="polite">
            {attendFlow.error}
          </Text>
        ) : null}
        {notice ? (
          <View style={{ marginTop: space.s12, padding: space.s14, backgroundColor: colors.inverse, borderRadius: radius.tile }}>
            <Text weight="semibold" color="onPrimary" accessibilityLiveRegion="polite" onPress={() => setNotice(null)}>
              {notice}
            </Text>
          </View>
        ) : null}

        <TodayCard today={today} onNotice={setNotice} />

        {/* 오늘 간식 카드 */}
        <View style={{ marginTop: space.s12, backgroundColor: colors.surface, borderRadius: radius.cardLg, paddingHorizontal: space.s20, paddingTop: space.s20, paddingBottom: space.s6 }}>
          {adsAvailable ? (
          <View style={{ flexDirection: 'row', alignItems: 'center' }}>
            <RingProgress value={adsWatched / adDailyLimit}>
              <Icon name="bowl" color="primary" />
            </RingProgress>
            <View style={{ marginLeft: space.s16, flex: 1 }}>
              <TitleSub
                title={`더기 간식 받기 ${adsWatched}/${adDailyLimit}`}
                sub={adDone ? '오늘 간식을 다 받았어요. 내일 또 만나요' : `광고 1번에 먹이 ${adFood}개`}
                titleSize="title4"
                titleWeight="heavy"
                subSize="label"
                gap={4}
              />
            </View>
          </View>
          ) : null}
          <View style={{ height: space.s8 }} />
          <MissionRow
            emoji="spiral-calendar"
            tile="primaryTint"
            title="출석체크"
            sub={attendance.state.attendedToday ? `${attendance.state.streak}일째 출석했어요` : `${nextAttendanceDay(attendance.state)}일째 이어가기`}
            trailing={attendance.state.attendedToday || !attendFlow.ready ? undefined : <SmallPrimaryButton label="출석하기" onPress={attend} />}
            onPress={attendance.state.attendedToday ? () => nav.push(routes.attendance) : attend}
          />
          {adDone || !adsAvailable ? null : (
            <MissionRow emoji="television" tile="tileSky" title="광고 보기" sub={`먹이 ${adFood}개 받기`} onPress={watchAd.isPending ? undefined : showAd} testID="home-watch-ad" />
          )}
          <MissionRow
            emoji="red-question-mark"
            tile="tileYellow"
            title="오늘의 퀴즈"
            sub={quizFinished ? '오늘 풀었어요' : '아직 안 풀었어요'}
            onPress={() => nav.push(routes.quiz)}
            showDivider={capabilities.steps}
            testID="home-quiz"
          />
          {capabilities.steps ? <MissionRow emoji="person-walking" tile="tileMint" title="걸음 수" sub="걸음 수를 연결하면 먹이를 받아요" showDivider={false} /> : null}
        </View>
      </View>
      {attendFlow.sheet}
    </ScrollView>
  );
}

function PetArt({ emoji, narrow, label }: { emoji: string; narrow: boolean; label: string }) {
  if (!isEmojiName(emoji)) return null;
  return (
    <View style={{ position: 'absolute', right: -10, bottom: narrow ? 64 : 66 }} pointerEvents="none">
      <Emoji name={emoji} size={narrow ? 84 : 104} label={label} />
    </View>
  );
}
