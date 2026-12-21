import { useEffect, useRef, useState } from 'react';
import { Animated, Easing, View } from 'react-native';
import Svg, { Ellipse } from 'react-native-svg';
import { formatNumber, hungerAt, hungerLabels, mealAt, mealsFedToday, petGrowth, speciesInfo, type PetSpecies } from '@dukbune/core';
import { Bounce, Emoji, Icon, PetArt, ProgressBar, Tap, Text, announce, colors, radius, space, useReduceMotion } from '@dukbune/ui';
import { useClock } from '../app/api';
import { usePet, useWallet } from '../app/server';
import { mealFedLines, petFedLine, petReunionLine, petTickledLine, petTouchLines } from './lines';
import type { useFeedPet } from './useFeedPet';

/** 방 그림 (위치는 방 크기 기준) */
const roomHeight = 360;
const floorHeight = 128;
const petBottom = 46;
const petSize = 176;
const heartSize = 36;
/** 이 간격 안에 다시 누르면 반응하지 않는다 */
const touchGapMs = 2000;
/** 이만큼 넘게 쓰다듬으면 "간지러워요!" 한 번 */
const tickleAfter = 10;
const flashMs = 1600;
/** 이만큼 지나면 배부름이 0 이 된다 */
const emptyAfterHours = 12;

/** 펫 방. 펫을 누르면 쓰다듬기 반응을 한다 (기획서 P0-5, 보상 없음). Flutter: pet_screen.dart _Room */
export function Room({ feeding }: { feeding: ReturnType<typeof useFeedPet> }) {
  const clock = useClock();
  const pet = usePet();
  const wallet = useWallet();
  const now = clock();
  const info = speciesInfo((pet.data?.species ?? 'dog') as PetSpecies);
  const growth = petGrowth(feeding.totalFed);
  const lastFedAt = feeding.pending > 0 ? now : (pet.data?.lastFedAt ?? null);
  const hunger = hungerAt(lastFedAt, now);
  const hours = lastFedAt ? (now.getTime() - lastFedAt.getTime()) / 3_600_000 : emptyAfterHours;
  const [width, setWidth] = useState(358);
  const mid = width / 2;

  const [reaction, setReaction] = useState(0);
  const [line, setLine] = useState<string | null>(null);
  const [hearts, setHearts] = useState(0);
  const touch = useRef({ at: 0, count: 0, tickled: false });
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  useEffect(() => () => void (timer.current && clearTimeout(timer.current)), []);
  const react = (text: string) => {
    setLine(text);
    setReaction((n) => n + 1);
    announce(text);
    if (timer.current) clearTimeout(timer.current);
    timer.current = setTimeout(() => setLine(null), flashMs);
  };

  // 먹이를 먹으면 냠냠 반응
  const before = useRef({ fed: feeding.totalFed, hunger, meals: mealsFedToday(wallet.data?.feedTimesToday ?? [], now) });
  useEffect(() => {
    const prev = before.current;
    if (feeding.totalFed > prev.fed && feeding.pending > 0) {
      const meal = mealAt(now);
      const firstMeal = meal && !prev.meals.has(meal.id);
      // 오래 쉬다 와서 먹이를 주면 반가워한다 (배고픔은 벌이 아니다)
      react(prev.hunger === 'waiting' ? petReunionLine : firstMeal ? mealFedLines[meal.id] : petFedLine);
      if (meal) prev.meals.add(meal.id);
    }
    before.current = { fed: feeding.totalFed, hunger, meals: prev.meals };
    // 먹은 수가 바뀔 때만 반응한다
  }, [feeding.totalFed]);

  const pat = () => {
    const t = touch.current;
    if (now.getTime() - t.at < touchGapMs) return;
    t.at = clock().getTime();
    t.count += 1;
    if (t.count > tickleAfter && !t.tickled) {
      t.tickled = true;
      return react(petTickledLine);
    }
    const lines = petTouchLines[hunger];
    setHearts((n) => n + 1);
    react(lines[Math.floor(Math.random() * lines.length)]!);
  };

  return (
    <View onLayout={(e) => setWidth(e.nativeEvent.layout.width)} style={{ height: roomHeight, borderRadius: radius.cardLg, overflow: 'hidden', backgroundColor: colors.tilePowder }}>
      <View style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: floorHeight, backgroundColor: colors.roomFloor }} />
      <View style={{ position: 'absolute', left: 0, right: 0, bottom: floorHeight, height: 6, backgroundColor: colors.roomFloorEdge }} />
      <View style={{ position: 'absolute', left: 24, top: 72 }}>
        <Emoji name="window" size={100} />
      </View>
      <View style={{ position: 'absolute', right: 22, bottom: 112 }}>
        <Emoji name="potted-plant" size={78} />
      </View>
      <View style={{ position: 'absolute', left: mid - 110, bottom: 40, width: 220, height: 44 }}>
        <Svg width={220} height={44} accessible={false}>
          <Ellipse cx={110} cy={22} rx={110} ry={22} fill={colors.roomRug} />
        </Svg>
      </View>
      <View style={{ position: 'absolute', left: mid - petSize / 2, bottom: petBottom }}>
        <Tap onPress={pat} accessibilityLabel={`${info.petName} 쓰다듬기`} testID="pat">
          <Bounce trigger={reaction}>
            <PetArt species={info.id} size={petSize} />
          </Bounce>
        </Tap>
      </View>
      <View pointerEvents="none" style={{ position: 'absolute', left: mid - heartSize / 2, bottom: petBottom + petSize - heartSize }}>
        <FloatUp trigger={hearts} />
      </View>
      <View style={{ position: 'absolute', right: 26, bottom: 22 }}>
        <Emoji name="bowl-with-spoon" size={56} label="밥그릇" />
      </View>

      {/* 성장 단계 */}
      <View
        accessible
        accessibilityLabel={`${growth.stage}단계 ${growth.stageName}, ${growth.grown ? '다 자랐어요' : `다음 단계까지 먹이 ${growth.foodToNextStage}개`}`}
        style={{ position: 'absolute', left: space.s16, right: space.s16, top: space.s16, minHeight: 44, paddingHorizontal: space.s16, borderRadius: radius.pill, backgroundColor: colors.surfaceTranslucent, flexDirection: 'row', alignItems: 'center', gap: space.s10 }}
      >
        <Text size="label" weight="heavy" color="primaryStrong" compact>{`${growth.stage}단계`}</Text>
        <Text size="label" weight="bold" compact>
          {growth.stageName}
        </Text>
        <View style={{ flex: 1 }}>
          <ProgressBar value={growth.stageProgress} />
        </View>
        <Text size="caption" weight="bold" color="sub" compact>
          {growth.grown ? '다 자랐어요' : `${formatNumber(growth.foodToNextStage)}개 더`}
        </Text>
      </View>

      {/* 배부름 */}
      <View style={{ position: 'absolute', left: space.s16, bottom: space.s16, minHeight: 40, paddingHorizontal: space.s14, borderRadius: radius.pill, backgroundColor: colors.surfaceTranslucent, flexDirection: 'row', alignItems: 'center', gap: space.s8 }}>
        <Text size="caption" weight="heavy" compact>
          배부름
        </Text>
        <View style={{ width: 72 }}>
          <ProgressBar value={Math.min(1, Math.max(0, 1 - hours / emptyAfterHours))} color={hunger === 'hungry' ? 'danger' : 'primary'} />
        </View>
        <Text size="caption2" weight="bold" color="sub" compact>
          {!lastFedAt ? '아직 안 먹음' : hours < 1 ? '방금 먹음' : `${Math.floor(hours)}시간 전에 먹음`}
        </Text>
      </View>

      {/* 말풍선 (반응 대사는 두 줄까지 넘어갈 수 있게 오른쪽 끝을 막는다) */}
      <View pointerEvents="none" style={{ position: 'absolute', left: mid + 57, right: space.s8, top: 128, flexDirection: 'row' }}>
        <View style={{ flexShrink: 1, paddingHorizontal: space.s12, paddingVertical: space.s8, backgroundColor: colors.surface, borderRadius: radius.bubble, borderBottomLeftRadius: radius.bubbleTail }}>
          <Text size="label" weight="bold" compact testID="pet-bubble">
            {line ?? hungerLabels[hunger]}
          </Text>
        </View>
      </View>
    </View>
  );
}

/** 쓰다듬으면 하트가 떠오르며 사라진다 */
function FloatUp({ trigger }: { trigger: number }) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(1)).current;
  useEffect(() => {
    if (trigger === 0) return;
    v.setValue(0);
    Animated.timing(v, { toValue: 1, duration: 900, easing: Easing.out(Easing.cubic), useNativeDriver: true }).start();
  }, [trigger, v]);
  const opacity = v.interpolate({ inputRange: [0, 0.2, 0.7, 1], outputRange: [0, 1, 1, 0] });
  const translateY = v.interpolate({ inputRange: [0, 1], outputRange: [0, reduce ? 0 : -48] });
  return (
    <Animated.View style={{ opacity, transform: [{ translateY }] }}>
      <Icon name="heart" size={heartSize} color="danger" filled />
    </Animated.View>
  );
}
