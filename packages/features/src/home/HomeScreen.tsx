import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { adDailyLimit, adFood, formatNumber, hungerAt, hungerLabels, mealStatusLabel, mealsFedToday, quizDone, speciesInfo } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { Art, Card, colors, HeaderIconButton, Icon, MascotAvatar, MissionRow, radius, space, Tap, Text } from '@dukbune/ui';
import { useClock } from '../app/api';
import { loadOf, LoadView } from '../app/load';
import { routes, useNavigator } from '../app/navigation';
import { useTabs } from '../app/tabs';
import { useQuiz } from '../app/quiz';
import { adErrorMessage, adMissMessage, snackAdPlacement as homePlacement, useAdAvailable, useAdUsed, useAttendance, usePet, useWallet, useWatchAd } from '../app/server';
import { useAttendanceFlow } from '../benefit/useAttendanceFlow';
import { usePetNews, useToday } from '../app/today';
import { PetHero } from './PetHero';
import { TodayCard } from './TodayCard';
import { mascotBubble } from './bubble';
import { useFeedBatch } from './useFeedBatch';

const coinArtSize = 32;

/**
 * 홈: 더기 안내 한 줄 → 펫(주인공) → 포인트 한 줄 → 오늘 할 일 → 더기 간식.
 * 채운 주황 버튼은 먹이 주기 하나만 둔다. 출석·퀴즈는 오늘 할 일에서만 보여 준다.
 * 아직 안 옮긴 것: 룰렛, 목표 상품·인기 기프티콘(교환 플래그 뒤).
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
  const [notice, setNotice] = useState<string | null>(null);
  const feeder = useFeedBatch(food, () => setNotice('먹이를 주지 못했어요. 잠시 뒤 다시 해 주세요'));
  const today = useToday();
  const petNews = usePetNews(today);

  const attend = attendFlow.start;
  const showAd = () =>
    watchAd.mutate(undefined, {
      onSuccess: (r) => setNotice(r.kind === 'rewarded' ? `먹이 ${r.food}개를 받았어요` : adMissMessage(r.reason)),
      onError: (e) => setNotice(adErrorMessage(e)),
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
  const openPet = () => (tabs ? tabs.select('pet') : nav.push(routes.pet));
  const points = formatNumber(wallet.data?.points ?? 0);
  const pointsToday = wallet.data?.pointsToday ?? 0;

  const load = loadOf(pet, wallet, attendance);
  if (load.state !== 'ready') return <LoadView load={load} />;

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.bg }} contentContainerStyle={{ paddingHorizontal: space.s16, paddingTop: space.s12, paddingBottom: space.s24, gap: space.s12 }} testID="home">
      <View style={{ flexDirection: 'row', alignItems: 'center' }}>
        <Tap onPress={onBubble} accessibilityLabel={bubble.message} style={{ flex: 1 }}>
          <View style={{ flexDirection: 'row', alignItems: 'center' }}>
            <MascotAvatar />
            <Text size="label" weight="semibold" leading="normal" keepAll style={{ marginLeft: space.s10, flex: 1 }}>
              {bubble.message}
            </Text>
          </View>
        </Tap>
        <HeaderIconButton icon="bell" label="알림함" onPress={() => nav.push(routes.inbox)} />
      </View>

      <PetHero
        info={info}
        mood={feeder.pending > 0 ? '냠냠!' : hungerLabels[hungerAt(lastFedAt, now)]}
        mealStatus={mealStatusLabel(mealsFedToday(wallet.data?.feedTimesToday ?? [], now), now)}
        news={petNews}
        food={Math.max(0, food - feeder.pending)}
        onOpen={openPet}
        onFeed={feed}
      />

      {attendFlow.error ? (
        <Text size="label" color="danger" announce="show">
          {attendFlow.error}
        </Text>
      ) : null}
      {notice ? (
        <View style={{ padding: space.s14, backgroundColor: colors.ink, borderRadius: radius.tile }}>
          <Text size="label" weight="semibold" color="onFill" announce="show" onPress={() => setNotice(null)}>
            {notice}
          </Text>
        </View>
      ) : null}

      <Tap
        onPress={() => nav.push(routes.points)}
        accessibilityLabel={`내 포인트 ${points}P${pointsToday > 0 ? `, 오늘 ${formatNumber(pointsToday)}P 받음` : ''}, 포인트 내역 보기`}
        testID="home-points-card"
        style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, paddingHorizontal: space.cardPad, paddingVertical: space.s16 }}
      >
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <Art name="coin" size={coinArtSize} />
          <View style={{ flex: 1, marginLeft: space.s12, marginRight: space.s4, flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between', columnGap: space.s8 }}>
            <Text weight="semibold">내 포인트</Text>
            <View style={{ flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', columnGap: space.s8 }}>
              {pointsToday > 0 ? (
                <Text size="caption" weight="semibold" color="successText">
                  {`오늘 +${formatNumber(pointsToday)}P`}
                </Text>
              ) : null}
              <Text size="title" weight="bold" testID="home-points">
                {`${points}P`}
              </Text>
            </View>
          </View>
          <Icon name="chevronRight" size="sm" color="chevron" />
        </View>
      </Tap>

      <TodayCard today={today} onNotice={setNotice} onAttend={attendFlow.ready ? attend : undefined} attending={attendFlow.pending} onMeal={openPet} onQuiz={() => nav.push(routes.quiz)} />

      {adsAvailable || capabilities.steps ? (
        <Card style={{ paddingVertical: space.s6 }}>
          {adsAvailable ? (
            <MissionRow
              art="food"
              tile="primaryTint"
              title={`더기 간식 받기 ${adsWatched}/${adDailyLimit}`}
              sub={watchAd.isPending ? '잠시만 기다려 주세요…' : adDone ? '오늘 간식을 다 받았어요. 내일 또 만나요' : `광고 1번 보면 먹이 ${adFood}개`}
              onPress={adDone || watchAd.isPending ? undefined : showAd}
              showDivider={capabilities.steps}
              testID="home-watch-ad"
            />
          ) : null}
          {capabilities.steps ? <MissionRow art="shoe" tile="tileMint" title="걸음 수" sub="걸음 수를 연결하면 먹이를 받아요" showDivider={false} /> : null}
        </Card>
      ) : null}
      {attendFlow.sheet}
    </ScrollView>
  );
}
