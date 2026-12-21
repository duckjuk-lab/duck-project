import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { adDailyLimit, adFood, daysToAttendanceGift, formatNumber, formatPoint, hungerAt, hungerLabels, mealBadge, mealsFedToday, nextAttendanceDay, quizDone, rouletteAdSpinLimit, speciesInfo, type PetSpecies } from '@dukbune/core';
import { FitBox,
  Bounce,
  CountUp,
  DividedRow,
  Emoji,
  EmojiTile,
  GrayWideButton,
  Icon,
  MascotBubble,
  isLargeText,
  OnPrimaryChip,
  PetArt,
  ProgressBar,
  RingProgress,
  SmallPrimaryButton,
  Tap,
  Text,
  TitleSub,
  colors,
  radius,
  size,
  space,
  FlashText,
  type ColorName,
  type EmojiName,
} from '@dukbune/ui';
import type { ReactNode } from 'react';
import { useClock } from '../app/api';
import { LoadView, loadOf } from '../app/load';
import { routes, useNavigator } from '../app/navigation';
import { useQuiz } from '../app/quiz';
import { useAttendance, usePet, useWallet } from '../app/server';
import { stepFood, stepGoal, useTodaySteps } from '../app/steps';
import { useGoPetSection, useGoTab } from '../app/tabs';
import { useToday } from '../app/today';
import { OfferDetailSheet } from '../benefit/OfferSheets';
import { useAttendanceFlow } from '../benefit/useAttendanceFlow';
import { PetNews } from '../pet/PetNews';
import { useFeedPet } from '../pet/useFeedPet';
import { useSnackAd } from '../rewards/useSnackAd';
import { popularGifticons, productById, type Product } from '../sample/catalog';
import { offerToCover, sampleOffers, topOfferPoints } from '../sample/offers';
import { useSample } from '../sample/store';
import { useOpenProduct } from '../sample/useOpenProduct';
import { mascotBubble } from './bubble';
import { TodayTasksCard } from './TodayTasks';

/** 펫 카드 아래쪽 그림·버튼 자리 */
const petTileBottom = 130;
const petFaceRight = -10;
const petFace = { narrow: { size: 84, bottom: 64 }, wide: { size: 104, bottom: 66 } };
const goalBarHeight = 4;
const rowEmojiSize = 28;
const bannerEmojiSize = 72;
const bannerTextRight = 130;
const bannerCountHeight = 24;
/** 이번 주 1위 카드 */
const topCardHeight = 200;
const topCupSize = 132;
const topCoffeeSize = 56;
const topCoffeeRight = 120;
const topTextWidth = 150;
const giftEmojiInRow = 44;

/** 펫·포인트 카드 줄 높이 (글자를 크게 하면 함께 늘어난다) */
const petRowHeight = 250;
/** 펫 카드가 이 폭보다 좁으면 펫 그림을 줄인다 */
const petTileNarrowWidth = 170;

/** 상품 이름 끝의 크기 표시(T)를 뗀다 */
const plainName = (p: Product) => p.name.replace(/ T$/, '');

/** 홈. Flutter: home/presentation/home_screen.dart */
export function HomeScreen() {
  const attendance = useAttendance();
  const wallet = useWallet();
  const pet = usePet();
  const load = loadOf(attendance, wallet, pet);
  return (
    <SafeAreaView edges={['top']} style={{ flex: 1, backgroundColor: colors.bg }}>
      <ScrollView testID="home" style={{ flex: 1, backgroundColor: colors.surface }} contentContainerStyle={{ flexGrow: 1 }}>
        {load.state === 'ready' ? (
          <>
            <TopArea />
            <View style={{ height: space.s32 }} />
            <PopularGifticons />
            <View style={{ height: space.s40 }} />
          </>
        ) : (
          <LoadView load={load} />
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

function TopArea() {
  const nav = useNavigator();
  const goTab = useGoTab();
  const attendance = useAttendance();
  const wallet = useWallet();
  const quiz = useQuiz('daily');
  const today = useToday();
  const ad = useSnackAd();
  const attend = useAttendanceFlow();
  const feeding = useFeedPet({ onAttend: attend.start });
  const goPet = useGoPetSection();
  const goalId = useSample((s) => s.goalProductId);
  const joined = useSample((s) => s.participations);
  const [offerOpen, setOfferOpen] = useState(false);
  const left = goalId ? productById(goalId).price - (wallet.data?.points ?? 0) : 0;
  const goalOffer = left > 0 ? offerToCover(sampleOffers, joined, left) : null;

  const bubble = mascotBubble({
    attendedToday: attendance.state.attendedToday,
    adsWatched: ad.watched,
    adCap: adDailyLimit,
    quizDone: quizDone(quiz.state),
    adsAvailable: ad.available,
    goalOffer: goalOffer?.shortName,
    adWaitMs: ad.waitMs(),
    tasksLeft: today.tasks.length - today.done,
    todayBoxOpened: today.todayBoxOpened,
  });
  const onBubble = {
    attend: attend.start,
    watchAd: ad.watch,
    quiz: () => nav.push(routes.quiz),
    feed: () => goTab('pet'),
    today: () => goPet('tasks'),
    goalOffer: () => setOfferOpen(true),
  }[bubble.action];

  return (
    <View style={{ backgroundColor: colors.bg, paddingHorizontal: space.s16, paddingTop: space.s18, paddingBottom: space.s24 }}>
      <View style={{ flexDirection: 'row', alignItems: 'center' }}>
        {/* 더기나 말풍선을 누르면 지금 할 일로 바로 간다 */}
        <Tap plain onPress={onBubble} accessibilityLabel={`더기: ${bubble.message}`} testID="mascot-bubble" style={{ flex: 1, flexDirection: 'row' }}>
          <MascotBubble message={bubble.message} />
        </Tap>
        <Tap onPress={() => nav.push(routes.inbox)} accessibilityLabel="알림" testID="open-inbox" style={{ marginLeft: space.s10, width: size.iconButton, height: size.iconButton, borderRadius: radius.pill, backgroundColor: colors.surface, alignItems: 'center', justifyContent: 'center' }}>
          <Icon name="bell" size="md" color="bell" filled />
        </Tap>
      </View>
      <View style={{ flexDirection: 'row', gap: space.s12, marginTop: space.s16, minHeight: petRowHeight }}>
        <PetTile feeding={feeding} />
        <PointTile />
      </View>
      {/* 펫이 먼저 거는 오늘의 한 줄 (누르면 펫 탭) */}
      <Tap plain onPress={() => goTab('pet')} style={{ marginTop: space.s12, minHeight: size.iconButton, justifyContent: 'center' }} testID="pet-news">
        <PetNews />
      </Tap>
      <View style={{ height: space.s12 }} />
      <TodayTasksCard />
      <View style={{ height: space.s12 }} />
      <TodayFoodCard onAttend={attend.start} />
      <View style={{ height: space.s16 }} />
      <AdBanner />
      {attend.sheet}
      {feeding.sheet}
      <OfferDetailSheet offer={offerOpen ? goalOffer : null} onClose={() => setOfferOpen(false)} />
    </View>
  );
}

function PetTile({ feeding }: { feeding: ReturnType<typeof useFeedPet> }) {
  const goTab = useGoTab();
  const clock = useClock();
  const pet = usePet();
  const wallet = useWallet();
  const [width, setWidth] = useState(petTileNarrowWidth);
  const now = clock();
  const info = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies);
  const mood = hungerLabels[feeding.pending > 0 ? 'full' : hungerAt(pet.data?.lastFedAt ?? null, now)];
  const meals = mealsFedToday([...(wallet.data?.feedTimesToday ?? []), ...(feeding.pending > 0 ? [now] : [])], now);
  // 밥 시간이 가까우면 밥 시간 배지, 아니면 먹이 수
  const foodLine = feeding.food === 0 ? '먹이가 없어요' : `먹이 ${feeding.food}개 있어요`;
  const line = mealBadge(meals, now) ?? foodLine;
  const face = width < petTileNarrowWidth ? petFace.narrow : petFace.wide;
  return (
    <View onLayout={(e) => setWidth(e.nativeEvent.layout.width)} style={{ flex: 1, borderRadius: radius.cardLg, backgroundColor: colors.primary, overflow: 'hidden' }}>
      <Tap onPress={() => goTab('pet')} testID="home-pet" accessibilityLabel={`${info.petName} 방으로, ${mood}, ${line}`} style={{ flex: 1, paddingHorizontal: space.s20, paddingTop: space.s22, paddingBottom: petTileBottom }}>
        <View style={{ position: 'absolute', right: petFaceRight, bottom: face.bottom }}>
          <Bounce trigger={feeding.totalFed}>
            <PetArt species={info.id} variant="face" size={face.size} />
          </Bounce>
        </View>
        <Text size="title4" weight="heavy" color="onPrimary" numberOfLines={1}>
          {info.petName}
        </Text>
        <FitBox always>
          <FlashText trigger={feeding.totalFed} normal={mood} flash="냠냠!" size="headline1" weight="heavy" color="onPrimary" announce="change" />
        </FitBox>
        <View style={{ marginTop: space.s6 }}>
          <OnPrimaryChip label={line} />
        </View>
      </Tap>
      <View style={{ position: 'absolute', left: space.s16, right: space.s16, bottom: space.s18 }}>
        <Tap onPress={feeding.feed} accessibilityLabel={`먹이 주기, ${foodLine}`} testID="feed" style={{ minHeight: size.buttonSm, borderRadius: radius.button, backgroundColor: colors.surface, alignItems: 'center', justifyContent: 'center' }}>
          <Text size="bodyLarge" weight="heavy" color="primaryStrong">
            먹이 주기
          </Text>
        </Tap>
      </View>
    </View>
  );
}

const giftEmojiSize = 30;

// 안쪽 여백은 한 겹 안에 둔다 (flex 칸에 두면 여백만큼 펫 카드보다 넓어진다)
function PointTile() {
  const goTab = useGoTab();
  const wallet = useWallet();
  const attendance = useAttendance();
  const goalId = useSample((s) => s.goalProductId);
  const reachedId = useSample((s) => s.goalReachedId);
  const points = wallet.data?.points ?? 0;
  const days = daysToAttendanceGift(attendance.state);
  const giftLine = days <= 0 ? '오늘 받을 수 있어요' : `${days}일 남았어요`;
  return (
    <View style={{ flex: 1, borderRadius: radius.cardLg, backgroundColor: colors.surface }}>
      <View style={{ flex: 1, padding: space.cardPad, justifyContent: 'space-between' }}>
        <Tap onPress={() => goTab('my')} testID="home-points" accessibilityLabel={`내 포인트 ${formatNumber(points)}포인트, 오늘 ${wallet.data?.pointsToday ?? 0}포인트 받았어요`}>
          <Text weight="bold" color="sub" numberOfLines={1}>
            내 포인트
          </Text>
          <CountUp value={points}>
            {(n) => (
              <View style={{ marginTop: space.s4 }}>
                <FitBox always>
                  <Text size="display2" weight="heavy">
                    {formatPoint(n)}
                  </Text>
                </FitBox>
              </View>
            )}
          </CountUp>
          <Text size="label" weight="bold" color="successText" numberOfLines={1} style={{ marginTop: space.s4 }}>
            {`오늘 +${formatPoint(wallet.data?.pointsToday ?? 0)}`}
          </Text>
        </Tap>
        {goalId ? (
          <GoalBox product={productById(goalId)} points={points} />
        ) : reachedId ? (
          <NextGoalBox reached={productById(reachedId)} />
        ) : (
          <View accessible accessibilityLabel={`선물 상자까지 ${giftLine}`} style={{ padding: space.s10, borderRadius: radius.button, backgroundColor: colors.bg }}>
            <PointLine emoji="wrapped-gift" title="선물 상자까지" sub={giftLine} />
          </View>
        )}
      </View>
    </View>
  );
}

function PointLine({ emoji, title, sub, strong }: { emoji: EmojiName; title: string; sub: string; strong?: boolean }) {
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center' }}>
      {/* 글자를 크게 쓰면 좁은 칸을 글자에 다 준다 */}
      {isLargeText() ? null : (
        <View style={{ marginRight: space.s8 }}>
          <Emoji name={emoji} size={giftEmojiSize} />
        </View>
      )}
      <View style={{ flex: 1 }}>
        <FitBox>
          <Text size="caption" weight="heavy">
            {title}
          </Text>
          <Text size="caption" weight={strong ? 'bold' : 'regular'} color={strong ? 'primaryStrong' : 'sub'}>
            {sub}
          </Text>
        </FitBox>
      </View>
    </View>
  );
}

/** 목표 상품 진행. 누르면 그 상품 교환 화면 */
function GoalBox({ product, points }: { product: Product; points: number }) {
  const open = useOpenProduct();
  const gate = useSample((s) => s.gate);
  const left = product.price - points;
  const [title, sub] =
    left > 0 ? [`${plainName(product)}까지`, `${formatPoint(left)} 남았어요`] : gate.gate === 'needAds' ? ['포인트는 다 모였어요!', `광고 ${gate.adsNeeded}번만 더`] : ['지금 바꿀 수 있어요', plainName(product)];
  return (
    <Tap onPress={() => open(product.id)} accessibilityLabel={`목표 상품, ${title} ${sub}`} testID="goal-box" style={{ padding: space.s10, borderRadius: radius.button, backgroundColor: left > 0 ? colors.bg : colors.primaryTint }}>
      {left > 0 ? (
        // 상품 이름이 길어도 읽히게 그림 없이 두 줄까지 쓴다
        <>
          <Text size="caption" weight="heavy" keepAll numberOfLines={2}>
            {title}
          </Text>
          <Text size="caption" weight="bold" color="primaryStrong">
            {sub}
          </Text>
        </>
      ) : (
        <PointLine emoji={product.emoji} title={title} sub={sub} strong />
      )}
      {left > 0 ? (
        <View style={{ marginTop: space.s6 }}>
          <ProgressBar value={points / product.price} height={goalBarHeight} trackColor="line" />
        </View>
      ) : null}
    </Tap>
  );
}

/** 목표 상품을 교환한 뒤: 다음 목표 고르기 */
function NextGoalBox({ reached }: { reached: Product }) {
  const nav = useNavigator();
  return (
    <Tap onPress={() => nav.push(routes.products)} accessibilityLabel={`${plainName(reached)} 받았어요. 다음 목표를 골라 볼까요?`} style={{ padding: space.s10, borderRadius: radius.button, backgroundColor: colors.primaryTint }}>
      <PointLine emoji={reached.emoji} title="목표 달성!" sub="다음 목표를 골라 볼까요?" strong />
    </Tap>
  );
}

/** 더기 간식 받기 카드: 출석·광고·퀴즈·걸음 */
function TodayFoodCard({ onAttend }: { onAttend: () => void }) {
  const nav = useNavigator();
  const goPet = useGoPetSection();
  const { state } = useAttendance();
  const ad = useSnackAd();
  const quiz = useQuiz('daily');
  const steps = useTodaySteps();
  const freeUsed = useSample((s) => s.rouletteFreeUsed);
  const adSpins = useSample((s) => s.rouletteAdSpins);
  const joined = useSample((s) => s.participations);
  const adDone = ad.reachedLimit;
  const freeSpin = adDone && !freeUsed;
  const solved = quizDone(quiz.state);
  return (
    <View style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, paddingHorizontal: space.s20, paddingTop: space.s20, paddingBottom: space.s6 }}>
      <View style={{ flexDirection: 'row', alignItems: 'center', marginBottom: space.s8 }}>
        <RingProgress value={ad.watched / adDailyLimit}>
          <Icon name="bowl" color="primary" />
        </RingProgress>
        <View style={{ flex: 1, marginLeft: space.s16 }}>
          <TitleSub
            title={`더기 간식 받기 ${ad.watched}/${adDailyLimit}`}
            sub={adDone ? '오늘 간식을 다 받았어요. 룰렛을 돌려 보세요' : ad.available ? `광고 1번에 먹이 ${adFood}개와 1~10P` : '출석하고 퀴즈를 맞히면 먹이가 생겨요'}
            titleSize="title4"
            titleWeight="heavy"
            subSize="label"
            gap={space.s4}
          />
        </View>
      </View>
      <MissionRow
        emoji="spiral-calendar"
        tile="primaryTint"
        title="출석체크"
        sub={state.attendedToday ? `${state.streak}일째 출석했어요` : `${nextAttendanceDay(state)}일째 이어가기`}
        button={state.attendedToday ? undefined : { label: '출석하기', onPress: onAttend, testID: 'attend' }}
        onPress={state.attendedToday ? () => nav.push(routes.attendance) : onAttend}
      />
      {adDone ? (
        <>
          <MissionRow
            emoji="wrapped-gift"
            tile="tileSky"
            title="오늘의 룰렛"
            sub={freeSpin ? '무료 1회 남았어요' : adSpins < rouletteAdSpinLimit ? '광고 보고 한 번 더' : '내일 다시 돌릴 수 있어요'}
            button={freeSpin ? { label: '돌리기', onPress: () => nav.push(routes.roulette) } : undefined}
            onPress={() => nav.push(routes.roulette)}
          />
          {/* 광고 한도를 다 쓴 뒤 남은 의욕을 충전소로 */}
          <MissionRow emoji="money-bag" tile="tileYellow" title="포인트 충전소" sub={`광고는 다 봤어요. 미션 하나에 최대 ${formatPoint(topOfferPoints(sampleOffers, joined))}`} onPress={() => nav.push(routes.pointStation)} />
        </>
      ) : ad.available ? (
        <MissionRow emoji="television" tile="tileSky" title="광고 보기" sub={`먹이 ${adFood}개 + 1~10P`} onPress={ad.watch} testID="snack-ad" />
      ) : null}
      <MissionRow emoji="red-question-mark" tile="tileYellow" title="오늘의 퀴즈" sub={solved ? '오늘 풀었어요' : '아직 안 풀었어요'} onPress={() => nav.push(routes.quiz)} showDivider={steps !== null} testID="open-quiz" />
      {steps !== null ? (
        <MissionRow emoji="person-walking" tile="tileMint" title="걸음 수" sub={`${formatNumber(stepGoal)}보면 먹이 ${stepFood}개 · 지금 ${formatNumber(steps)}걸음`} showDivider={false} onPress={() => goPet('steps')} />
      ) : null}
    </View>
  );
}

interface MissionRowProps {
  emoji: EmojiName;
  tile: ColorName;
  title: string;
  sub: string;
  onPress: () => void;
  button?: { label: string; onPress: () => void; testID?: string };
  showDivider?: boolean;
  testID?: string;
}

/** 줄 끝 버튼은 줄을 누르는 영역 밖에 나란히 둔다 (버튼 안에 버튼을 넣지 않는다) */
function MissionRow({ emoji, tile, title, sub, onPress, button, showDivider = true, testID }: MissionRowProps) {
  const body: ReactNode = (
    <>
      <EmojiTile name={emoji} color={tile} tileSize={size.tileSm} emojiSize={rowEmojiSize} />
      <View style={{ flex: 1, marginLeft: space.s14 }}>
        <TitleSub title={title} sub={sub} />
      </View>
    </>
  );
  if (button) {
    return (
      <DividedRow showDivider={showDivider}>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <Tap onPress={onPress} accessibilityLabel={`${title}, ${sub}`} style={{ flex: 1, flexDirection: 'row', alignItems: 'center' }}>
            {body}
          </Tap>
          <SmallPrimaryButton label={button.label} onPress={button.onPress} testID={button.testID} />
        </View>
      </DividedRow>
    );
  }
  return (
    <DividedRow onPress={onPress} showDivider={showDivider} accessibilityLabel={`${title}, ${sub}`}>
      <View testID={testID} style={{ flexDirection: 'row', alignItems: 'center' }}>
        {body}
        <Icon name="chevronRight" size="sm" color="chevron" />
      </View>
    </DividedRow>
  );
}

const bannerHeight = 116;
const bannerArtWidth = 120;
/** 홈 배너에 보여 주는 포인트 충전소 광고 */
const bannerOffer = sampleOffers[0]!;

function AdBanner() {
  const goTab = useGoTab();
  const points = formatPoint(bannerOffer.points);
  return (
    <Tap onPress={() => goTab('benefit')} testID="home-banner" accessibilityLabel={`제휴 광고: ${bannerOffer.title}만 해도 ${points} 적립`} style={{ minHeight: bannerHeight, borderRadius: radius.cardLg, backgroundColor: colors.inverse, overflow: 'hidden' }}>
      <View style={{ position: 'absolute', right: 0, top: 0, bottom: 0, width: bannerArtWidth, backgroundColor: colors.inverseRaised, alignItems: 'center', justifyContent: 'center' }}>
        <Emoji name="shield" size={bannerEmojiSize} />
      </View>
      <View style={{ paddingLeft: space.s24, paddingTop: space.s22, paddingBottom: space.s16, paddingRight: bannerTextRight }}>
        <Text size="title3" weight="heavy" color="onFill" leading="tight" numberOfLines={2} adjustsFontSizeToFit>
          {`펫보험 견적만 받아도\n${points} 적립`}
        </Text>
        <Text size="caption" weight="semibold" color="onInverseSub" style={{ marginTop: space.s6 }}>
          제휴 광고 자리
        </Text>
      </View>
      <View style={{ position: 'absolute', right: space.s12, bottom: space.s12, height: bannerCountHeight, paddingHorizontal: space.s10, borderRadius: radius.pill, backgroundColor: colors.scrim, justifyContent: 'center' }}>
        <Text size="caption2" weight="bold" color="onFill" compact>
          1 / 3 +
        </Text>
      </View>
    </Tap>
  );
}

/** 인기 기프티콘 (가로로 넘기지 않고 한 묶음만) */
function PopularGifticons() {
  const nav = useNavigator();
  const open = useOpenProduct();
  const top = popularGifticons[0]!;
  return (
    <View style={{ paddingHorizontal: space.s16 }}>
      <Text size="headline3" weight="heavy" leading="tight" accessibilityRole="header">
        {'요즘 제일 많이\n바꾸는 기프티콘'}
      </Text>
      <Tap onPress={() => open(top.id)} accessibilityLabel={`이번 주 1위 ${top.name}, ${formatNumber(top.price)}포인트`} testID="popular-top" style={{ marginTop: space.s18, height: topCardHeight, borderRadius: radius.cardSm, backgroundColor: colors.primaryTint, overflow: 'hidden' }}>
        <View style={{ position: 'absolute', right: space.s18, bottom: space.s14, transform: [{ rotate: '-12deg' }] }}>
          <Emoji name="cup-with-straw" size={topCupSize} />
        </View>
        <View style={{ position: 'absolute', right: topCoffeeRight, bottom: space.s18 }}>
          <Emoji name="hot-beverage" size={topCoffeeSize} />
        </View>
        <View style={{ position: 'absolute', left: space.s20, top: space.s20, width: topTextWidth }}>
          <Text size="label" weight="semibold" color="primaryStrong">
            이번 주 1위
          </Text>
          <Text size="title3" weight="heavy" leading="tight" keepAll style={{ marginTop: space.s4 }}>
            {top.name.replace(/ T$/, '\u00A0T')}
          </Text>
          <Text size="bodyLarge" weight="heavy" color="primaryStrong" style={{ marginTop: space.s8 }}>
            {formatPoint(top.price)}
          </Text>
        </View>
      </Tap>
      {popularGifticons.map((p, i) => (
        <DividedRow key={p.id} onPress={() => open(p.id)} showDivider={i < popularGifticons.length - 1} accessibilityLabel={`${p.name}, ${formatNumber(p.price)}포인트`}>
          <View style={{ flexDirection: 'row', alignItems: 'center' }}>
            <EmojiTile name={p.emoji} color={p.tile} tileSize={size.listThumb} emojiSize={giftEmojiInRow} tileRadius={radius.button} />
            <View style={{ flex: 1, marginLeft: space.s16, gap: space.s2 }}>
              <Text size="label" color="sub">
                {p.category}
              </Text>
              <Text size="subtitle" weight="medium" keepAll>
                {p.name}
              </Text>
              <Text size="title4" weight="heavy">{formatPoint(p.price)}</Text>
            </View>
          </View>
        </DividedRow>
      ))}
      <View style={{ height: space.s8 }} />
      <GrayWideButton label="더보기" accessibilityLabel="요즘 제일 많이 바꾸는 기프티콘 더보기" onPress={() => nav.push(routes.products)} />
    </View>
  );
}
