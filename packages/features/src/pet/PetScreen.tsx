import { useEffect, useRef, useState, type ReactNode, type RefObject } from 'react';
import { ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { rejectReason } from '@dukbune/api';
import { affectionDailyPlays, affectionLevel, affectionPlaysLeft, emptyAffection, fedCompareLabel, formatNumber, hungerAt, josa, mealAt, meals, mealsFedToday, petGiftWon, petGrowth, speciesInfo, type PetSpecies, type TodayTask } from '@dukbune/core';
import { Emoji, EmojiTile, Icon, Nudge, OnPrimaryChip, ProgressBar, SectionHeader, SmallPrimaryButton, Tap, Text, colors, radius, showToast, size, space, stroke, type ColorName, type EmojiName } from '@dukbune/ui';
import { useRewardHaptic } from '../app/haptics';
import { routes, useNavigator } from '../app/navigation';
import { useClock } from '../app/api';
import { LoadView, loadOf } from '../app/load';
import { useAffection, usePet, usePlay, useWallet } from '../app/server';
import { stepFood, stepGoal, useStepReward, useTodaySteps } from '../app/steps';
import { useAttendanceFlow } from '../benefit/useAttendanceFlow';
import { TodayTaskList } from '../home/TodayTasks';
import { useSample, useSampleStore, type PetSection } from '../sample/store';
import { PetNews } from './PetNews';
import { Room } from './Room';
import { useFeedPet } from './useFeedPet';

const mealChipHeight = 36;
const mealDot = 8;
const actionEmojiSize = 34;
const claimHeight = 34;
const stepBarHeight = 6;
const stepRewardWidth = 64;
/** 애정도 하트 칸 */
const affectionHearts = 5;
const decorTileSize = 120;
const decorEmojiSize = 72;

/** 펫 탭: 방, 먹이 주기, 오늘 할 일, 걸음 보상, 꾸미기. Flutter: pet/presentation/pet_screen.dart */
export function PetScreen() {
  const load = loadOf(usePet(), useWallet());
  const scroll = useRef<ScrollView>(null);
  return (
    <SafeAreaView edges={['top']} style={{ flex: 1, backgroundColor: colors.bg }}>
      <ScrollView ref={scroll} testID="pet" style={{ flex: 1, backgroundColor: colors.surface }} contentContainerStyle={{ flexGrow: 1 }}>
        {load.state === 'ready' ? <Content scroll={scroll} /> : <LoadView load={load} />}
      </ScrollView>
    </SafeAreaView>
  );
}

/** 자리 위에 남겨 두는 여백 */
const sectionTopGap = 16;
/** 탭이 바뀌어 자리가 잡힌 뒤에 내려간다 */
const sectionScrollDelayMs = 80;

/** 다른 화면이나 위쪽 버튼에서 고른 자리까지 내려간다. 자리는 onLayout 으로 잰다 */
function usePetSections(scroll: RefObject<ScrollView | null>) {
  const store = useSampleStore();
  const wanted = useSample((s) => s.petSection);
  const [body, setBody] = useState(0);
  const [tops, setTops] = useState<Partial<Record<PetSection, number>>>({});
  const top = wanted === 'top' ? 0 : wanted && tops[wanted] !== undefined && body > 0 ? body + tops[wanted] - sectionTopGap : null;
  useEffect(() => {
    if (top === null) return;
    const t = setTimeout(() => {
      scroll.current?.scrollTo({ y: top, animated: true });
      store.setState({ petSection: null });
    }, sectionScrollDelayMs);
    return () => clearTimeout(t);
  }, [top, scroll, store]);
  return {
    go: (petSection: PetSection) => store.setState({ petSection }),
    onBody: (y: number) => setBody(y),
    onSection: (id: PetSection) => (e: { nativeEvent: { layout: { y: number } } }) => {
      const { y } = e.nativeEvent.layout;
      setTops((t) => (t[id] === y ? t : { ...t, [id]: y }));
    },
  };
}

function Content({ scroll }: { scroll: RefObject<ScrollView | null> }) {
  const nav = useNavigator();
  const sections = usePetSections(scroll);
  const attend = useAttendanceFlow();
  const feeding = useFeedPet({ onAttend: attend.start });
  const steps = useTodaySteps();
  const onTask = (id: Exclude<TodayTask['id'], 'boxes'>) =>
    ({
      attend: attend.start,
      // 밥 시간 칸과 먹이 주기 버튼이 있는 맨 위로
      meal: () => sections.go('top'),
      quiz: () => nav.push(routes.quiz),
    })[id]();
  return (
    <>
      <View style={{ backgroundColor: colors.bg, paddingHorizontal: space.s16, paddingTop: space.s20, paddingBottom: space.s24, gap: space.s12 }}>
        <Text size="headline2" weight="heavy" accessibilityRole="header">
          내 펫의 방
        </Text>
        <PetNews />
        <MealRow justFed={feeding.pending > 0} />
        <Room feeding={feeding} />
        <AffectionRow />
        <ActionButtons feeding={feeding} onSteps={steps === null ? null : () => sections.go('steps')} onDecor={() => sections.go('decor')} />
      </View>
      <View onLayout={(e) => sections.onBody(e.nativeEvent.layout.y)} style={{ paddingHorizontal: space.s16, paddingTop: space.s24 }}>
        <GoalCard totalFed={feeding.totalFed} fedToday={feeding.fedToday} />
        <View onLayout={sections.onSection('tasks')} style={{ marginTop: space.s32 }}>
          <Title style={{ marginBottom: space.s4 }}>오늘 할 일</Title>
          <TodayTaskList onTask={onTask} />
        </View>
        {/* 걸음 수는 권한이 없는 사람도 있어 오늘 할 일과 따로 둔다 */}
        {steps !== null ? (
          <View onLayout={sections.onSection('steps')} style={{ marginTop: space.s36 }}>
            <Title>걸음 보상</Title>
            <StepMission steps={steps} />
          </View>
        ) : null}
        <View onLayout={sections.onSection('decor')} style={{ marginTop: space.s36, marginBottom: space.s14 }}>
          <SectionHeader title="펫 꾸미기" />
        </View>
      </View>
      <DecorList />
      <View style={{ height: space.s40 }} />
      {attend.sheet}
      {feeding.sheet}
    </>
  );
}

function Title({ children, style }: { children: string; style?: object }) {
  return (
    <Text size="title2" weight="heavy" accessibilityRole="header" style={style}>
      {children}
    </Text>
  );
}

/** 밥 시간 3칸 (아침·점심·저녁). 먹은 끼니는 채워지고 지금 끼니는 테두리 */
function MealRow({ justFed }: { justFed: boolean }) {
  const now = useClock()();
  const wallet = useWallet();
  const fed = mealsFedToday([...(wallet.data?.feedTimesToday ?? []), ...(justFed ? [now] : [])], now);
  const current = mealAt(now)?.id;
  return (
    <View style={{ flexDirection: 'row', gap: space.s8 }}>
      {meals.map((m) => {
        const ate = fed.has(m.id);
        const here = m.id === current;
        return (
          <View
            key={m.id}
            accessible
            accessibilityLabel={`${m.label}밥 ${ate ? '먹었어요' : here ? '지금 밥 시간' : '아직'}`}
            testID={`meal-${m.id}`}
            style={{
              flex: 1,
              minHeight: mealChipHeight,
              borderRadius: radius.button,
              flexDirection: 'row',
              alignItems: 'center',
              justifyContent: 'center',
              backgroundColor: ate ? colors.primaryTint : colors.surface,
              borderWidth: here ? stroke.selected : stroke.line,
              borderColor: here && !ate ? colors.primary : colors.line,
            }}
          >
            <View style={{ width: mealDot, height: mealDot, borderRadius: radius.pill, backgroundColor: ate ? colors.primary : colors.line, marginRight: space.s6 }} />
            <Text size="label" weight="bold" color={ate || here ? 'primaryStrong' : 'sub'} compact>
              {m.label}
            </Text>
          </View>
        );
      })}
    </View>
  );
}

/** 애정도: 먹이 성장(주황 막대)과 구분되는 분홍 하트 + 놀아주기. 하루 횟수는 서버가 센다 (확정안 3-5) */
function AffectionRow() {
  const now = useClock()();
  const pet = usePet();
  const affection = useAffection();
  const play = usePlay();
  const haptic = useRewardHaptic();
  const record = affection.data ?? emptyAffection;
  const level = affectionLevel(record.points);
  const left = affectionPlaysLeft(record, now);
  const name = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies).petName;
  const filled = Math.floor(level.progress * affectionHearts);
  const enough = () => showToast('오늘은 충분히 놀았어요. 내일 또 놀아요');
  const onPlay = () => {
    if (play.isPending) return;
    if (left <= 0) return enough();
    play.mutate(undefined, {
      onSuccess: (r) => {
        const after = affectionLevel(r.points);
        haptic();
        showToast(after.level > level.level ? `${josa(name, '와', '과')} ${after.title} 사이가 됐어요` : `${josa(name, '가', '이')} 좋아해요 · 애정도 +1`);
      },
      onError: (e) => (rejectReason(e) === 'no_plays_left' ? enough() : showToast('같이 놀지 못했어요. 잠시 뒤 다시 해 주세요')),
    });
  };
  // 기록을 못 읽었으면 처음 상태로 잘못 보여 주지 않는다
  if (!affection.data) return null;
  return (
    <View testID="affection" style={{ flexDirection: 'row', alignItems: 'center', paddingLeft: space.s16, paddingRight: space.s10, paddingVertical: space.s6, borderRadius: radius.tile, backgroundColor: colors.affectionTint }}>
      <View accessible accessibilityLabel={`애정도 ${level.level}레벨 ${level.title}, ${level.maxLevel ? '최고 레벨' : `다음 레벨까지 ${level.toNext}`}`} style={{ flex: 1, marginRight: space.s8 }}>
        <Text size="label" weight="heavy" keepAll>{`애정도 Lv.${level.level} ${level.title}`}</Text>
        <View style={{ flexDirection: 'row', gap: space.s2, marginTop: space.s4 }}>
          {Array.from({ length: affectionHearts }, (_, i) => (
            <Icon key={i} name="heart" size="sm" color="affection" filled={i < filled} />
          ))}
        </View>
      </View>
      <SmallPrimaryButton label={left > 0 ? `놀아주기 ${left}/${affectionDailyPlays}` : '내일 또 놀아요'} accessibilityLabel={left > 0 ? `놀아주기, 오늘 ${left}번 남았어요` : '내일 또 놀아요'} muted={left <= 0} onPress={onPlay} testID="play" />
    </View>
  );
}

const actionHeight = 96;

function ActionButtons({ feeding, onSteps, onDecor }: { feeding: ReturnType<typeof useFeedPet>; onSteps: (() => void) | null; onDecor: () => void }) {
  const now = useClock()();
  const pet = usePet();
  const { food } = feeding;
  // 배고픈데 먹이가 있으면 먹이 주기 버튼이 몇 번 커졌다 작아진다
  const nudge = feeding.pending === 0 && food > 0 && hungerAt(pet.data?.lastFedAt ?? null, now) === 'hungry';
  const left = food === 0 ? '먹이 없음' : `${formatNumber(food)}개 남음`;
  const button = (
    <Tap onPress={feeding.feed} onLongPress={feeding.holdStart} onPressOut={feeding.holdEnd} accessibilityLabel={`먹이 주기, ${left}`} testID="feed" style={{ minHeight: actionHeight, borderRadius: radius.buttonLg, backgroundColor: colors.primary, padding: space.s8, alignItems: 'center', justifyContent: 'center' }}>
      <Icon name="bowl" size="xxl" color="onPrimary" />
      <Text size="subtitle" weight="heavy" color="onPrimary" compact style={{ marginTop: space.s6 }}>
        먹이 주기
      </Text>
      <View style={{ alignItems: 'center', marginTop: space.s2 }}>
        <OnPrimaryChip label={left} />
      </View>
    </Tap>
  );
  return (
    <View style={{ flexDirection: 'row', gap: space.s10 }}>
      <View style={{ flex: 13 }}>{nudge ? <Nudge>{button}</Nudge> : button}</View>
      {onSteps ? <WhiteButton emoji="person-walking" label="걸음 보상" onPress={onSteps} /> : null}
      <WhiteButton emoji="t-shirt" label="꾸미기" onPress={onDecor} />
    </View>
  );
}

function WhiteButton({ emoji, label, onPress }: { emoji: EmojiName; label: string; onPress: () => void }) {
  return (
    <Tap onPress={onPress} accessibilityLabel={label} style={{ flex: 10, minHeight: actionHeight, borderRadius: radius.buttonLg, backgroundColor: colors.surface, padding: space.s8, alignItems: 'center', justifyContent: 'center' }}>
      <Emoji name={emoji} size={actionEmojiSize} />
      <Text size="bodyLarge" weight="bold" align="center" compact style={{ marginTop: space.s8 }}>
        {label}
      </Text>
    </Tap>
  );
}

function GoalCard({ totalFed, fedToday }: { totalFed: number; fedToday: number }) {
  const fedYesterday = useWallet().data?.fedYesterday ?? null;
  const growth = petGrowth(totalFed);
  return (
    <View style={{ paddingHorizontal: space.s18, paddingVertical: space.s16, borderRadius: radius.card, backgroundColor: colors.primaryTint }} testID="goal-card">
      <Text size="caption" weight="bold" color="primaryStrong">
        {growth.grown ? '다 키웠어요' : '다 키우면'}
      </Text>
      <Text size="subtitle" weight="heavy" leading="tight" style={{ marginTop: space.s4 }}>{`${formatNumber(petGiftWon)}원 기프티콘`}</Text>
      <Text size="caption" color="sub" keepAll style={{ marginTop: space.s6 }}>
        {growth.grown ? '기프티콘함으로 보내 드렸어요' : `먹이 ${formatNumber(growth.foodToGrow)}개 더, 매일 오면 약 ${growth.daysToFullyGrown}일`}
      </Text>
      {/* 적게 먹은 날을 탓하지 않고 어제 양만 알려 준다 */}
      <View style={{ flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', columnGap: space.s6, marginTop: space.s12, paddingTop: space.s12, borderTopWidth: stroke.line, borderTopColor: colors.primarySoft }} testID="fed-today">
        <Text size="caption" weight="bold">
          오늘 먹인 양
        </Text>
        <Text size="subtitle" weight="heavy" color="primaryStrong" style={{ flexGrow: 1 }}>{`${formatNumber(fedToday)}개`}</Text>
        {fedYesterday === null ? null : (
          <Text size="caption" color="sub">
            {fedCompareLabel(fedToday, fedYesterday)}
          </Text>
        )}
      </View>
    </View>
  );
}

function StepMission({ steps }: { steps: number }) {
  const haptic = useRewardHaptic();
  const { claimed, claim } = useStepReward();
  const now = Math.min(steps, stepGoal);
  const onClaim = () => {
    if (claim.isPending) return;
    claim.mutate(undefined, {
      onSuccess: () => {
        haptic();
        showToast(`먹이 ${stepFood}개를 받았어요`);
      },
      onError: () => showToast('먹이를 받지 못했어요. 잠시 뒤 다시 해 주세요'),
    });
  };
  const trailing: ReactNode = claimed ? (
    <Text weight="bold" color="sub">
      받았어요
    </Text>
  ) : steps >= stepGoal ? (
    <SmallPrimaryButton label="받기" height={claimHeight} paddingHorizontal={space.s12} onPress={onClaim} testID="claim-steps" />
  ) : (
    <Text size="subtitle" weight="heavy" color="primary">{`먹이 +${stepFood}`}</Text>
  );
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s14, borderBottomWidth: stroke.line, borderBottomColor: colors.line }}>
      <View style={{ flex: 1, marginRight: space.s14 }}>
        <View style={{ flexDirection: 'row', alignItems: 'baseline', marginBottom: space.s10 }}>
          <Text size="bodyLarge" weight="bold" keepAll style={{ flex: 1 }}>{`걸음 ${formatNumber(stepGoal)}보 걷기`}</Text>
          <Text size="caption" weight="bold" color="sub" style={{ marginLeft: space.s8 }}>{`${formatNumber(now)}/${formatNumber(stepGoal)}`}</Text>
        </View>
        <ProgressBar value={now / stepGoal} height={stepBarHeight} />
      </View>
      <View style={{ minWidth: stepRewardWidth, minHeight: size.iconButton, alignItems: 'flex-end', justifyContent: 'center' }}>{trailing}</View>
    </View>
  );
}

const decor: readonly { emoji: EmojiName; name: string; tile: ColorName; price: string; owned?: boolean }[] = [
  { emoji: 'billed-cap', name: '오리 모자', tile: 'primaryTint', price: '300P' },
  { emoji: 'scarf', name: '체크 스카프', tile: 'tileBlue', price: '보유 중', owned: true },
  { emoji: 'teddy-bear', name: '곰돌이 인형', tile: 'tileLilac', price: '800P' },
];

/** 꾸미기 예시 (서버에 아직 없다) */
function DecorList() {
  return (
    <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ flexGrow: 0 }} contentContainerStyle={{ paddingHorizontal: space.s16, gap: space.s12 }}>
      {decor.map((d) => (
        <View key={d.name} accessible accessibilityLabel={`${d.name}, ${d.price}`} style={{ width: decorTileSize }}>
          <EmojiTile name={d.emoji} color={d.tile} tileSize={decorTileSize} emojiSize={decorEmojiSize} tileRadius={radius.card} />
          <Text weight="semibold" style={{ marginTop: space.s8 }}>
            {d.name}
          </Text>
          <Text size={d.owned ? 'label' : 'bodyLarge'} weight={d.owned ? 'bold' : 'heavy'} color={d.owned ? 'sub' : 'ink'}>
            {d.price}
          </Text>
        </View>
      ))}
    </ScrollView>
  );
}
