import type { ReactNode } from 'react';
import { ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { formatNumber, hungerAt, mealAt, meals, mealsFedToday, petGiftWon, petGrowth } from '@dukbune/core';
import { Emoji, EmojiTile, Icon, Nudge, ProgressBar, SmallPrimaryButton, Tap, Text, colors, radius, showComingSoon, showToast, size, space, stroke, type ColorName, type EmojiName } from '@dukbune/ui';
import { useRewardHaptic } from '../app/haptics';
import { useClock } from '../app/api';
import { LoadView, loadOf } from '../app/load';
import { usePet, useWallet } from '../app/server';
import { stepFood, stepGoal, useStepReward, useTodaySteps } from '../app/steps';
import { useAttendanceFlow } from '../benefit/useAttendanceFlow';
import { TodayTaskList } from '../home/TodayTasks';
import { PetNews } from './PetNews';
import { Room } from './Room';
import { useFeedPet } from './useFeedPet';

const mealChipHeight = 36;
const mealDot = 8;
const actionEmojiSize = 34;
const claimHeight = 34;
const stepBarHeight = 6;
const stepRewardWidth = 64;
const decorTileSize = 120;
const decorEmojiSize = 72;

/** 펫 탭: 방, 먹이 주기, 오늘 할 일, 걸음 보상, 꾸미기. Flutter: pet/presentation/pet_screen.dart */
export function PetScreen() {
  const load = loadOf(usePet(), useWallet());
  return (
    <SafeAreaView edges={['top']} style={{ flex: 1, backgroundColor: colors.bg }}>
      <ScrollView testID="pet" style={{ flex: 1, backgroundColor: colors.surface }} contentContainerStyle={{ flexGrow: 1 }}>
        {load.state === 'ready' ? <Content /> : <LoadView load={load} />}
      </ScrollView>
    </SafeAreaView>
  );
}

function Content() {
  const attend = useAttendanceFlow();
  const feeding = useFeedPet({ onAttend: attend.start });
  const steps = useTodaySteps();
  return (
    <>
      <View style={{ backgroundColor: colors.bg, paddingHorizontal: space.s16, paddingTop: space.s20, paddingBottom: space.s24, gap: space.s12 }}>
        <Text size="headline2" weight="heavy" accessibilityRole="header">
          내 펫의 방
        </Text>
        <PetNews />
        <MealRow justFed={feeding.pending > 0} />
        <Room feeding={feeding} />
        <ActionButtons feeding={feeding} />
      </View>
      <View style={{ paddingHorizontal: space.s16, paddingTop: space.s24 }}>
        <GoalCard totalFed={feeding.totalFed} />
        <Title style={{ marginTop: space.s32, marginBottom: space.s4 }}>오늘 할 일</Title>
        <TodayTaskList />
        {/* 걸음 수는 권한이 없는 사람도 있어 오늘 할 일과 따로 둔다 */}
        {steps !== null ? (
          <>
            <Title style={{ marginTop: space.s36 }}>걸음 보상</Title>
            <StepMission steps={steps} />
          </>
        ) : null}
        <View style={{ flexDirection: 'row', alignItems: 'center', marginTop: space.s36, marginBottom: space.s14 }}>
          <Title style={{ flex: 1 }}>펫 꾸미기</Title>
          <Tap plain onPress={showComingSoon} accessibilityLabel="펫 꾸미기 전체 보기" style={{ minHeight: size.iconButton, justifyContent: 'center' }}>
            <Text size="label" color="sub">
              전체 보기
            </Text>
          </Tap>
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

const actionHeight = 96;

function ActionButtons({ feeding }: { feeding: ReturnType<typeof useFeedPet> }) {
  const now = useClock()();
  const pet = usePet();
  const { food } = feeding;
  // 배고픈데 먹이가 있으면 먹이 주기 버튼이 몇 번 커졌다 작아진다
  const nudge = feeding.pending === 0 && food > 0 && hungerAt(pet.data?.lastFedAt ?? null, now) === 'hungry';
  const left = food === 0 ? '먹이 없음' : `${formatNumber(food)}개 남음`;
  const button = (
    <Tap onPress={feeding.feed} accessibilityLabel={`먹이 주기, ${left}`} testID="feed" style={{ minHeight: actionHeight, borderRadius: radius.buttonLg, backgroundColor: colors.primary, padding: space.s8, alignItems: 'center', justifyContent: 'center' }}>
      <Icon name="bowl" size="xxl" color="onPrimary" />
      <Text size="subtitle" weight="heavy" color="onPrimary" style={{ marginTop: space.s6 }}>
        먹이 주기
      </Text>
      <Text size="caption2" weight="bold" color="onPrimarySub">
        {left}
      </Text>
    </Tap>
  );
  return (
    <View style={{ flexDirection: 'row', gap: space.s10 }}>
      <View style={{ flex: 13 }}>{nudge ? <Nudge>{button}</Nudge> : button}</View>
      <WhiteButton emoji="person-walking" label="걸음 보상" />
      <WhiteButton emoji="t-shirt" label="꾸미기" />
    </View>
  );
}

function WhiteButton({ emoji, label }: { emoji: EmojiName; label: string }) {
  return (
    <Tap onPress={showComingSoon} accessibilityLabel={label} style={{ flex: 10, minHeight: actionHeight, borderRadius: radius.buttonLg, backgroundColor: colors.surface, padding: space.s8, alignItems: 'center', justifyContent: 'center' }}>
      <Emoji name={emoji} size={actionEmojiSize} />
      <Text size="bodyLarge" weight="bold" align="center" style={{ marginTop: space.s8 }}>
        {label}
      </Text>
    </Tap>
  );
}

function GoalCard({ totalFed }: { totalFed: number }) {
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
        <Tap plain key={d.name} onPress={showComingSoon} accessibilityLabel={`${d.name}, ${d.price}`} style={{ width: decorTileSize }}>
          <EmojiTile name={d.emoji} color={d.tile} tileSize={decorTileSize} emojiSize={decorEmojiSize} tileRadius={radius.card} />
          <Text weight="semibold" style={{ marginTop: space.s8 }}>
            {d.name}
          </Text>
          <Text size={d.owned ? 'label' : 'bodyLarge'} weight={d.owned ? 'bold' : 'heavy'} color={d.owned ? 'sub' : 'ink'}>
            {d.price}
          </Text>
        </Tap>
      ))}
    </ScrollView>
  );
}
