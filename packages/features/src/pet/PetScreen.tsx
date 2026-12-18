import { useRef, useState } from 'react';
import { Animated, ScrollView, View } from 'react-native';
import {
  adFood,
  affectionDailyPlays,
  affectionLevel,
  affectionPlaysLeft,
  emptyAffection,
  formatNumber,
  hungerAt,
  hungerLabels,
  mealAt,
  meals,
  mealsFedToday,
  petGiftWon,
  petGrowth,
  speciesInfo,
} from '@dukbune/core';
import { rejectReason } from '@dukbune/api';
import { colors, Emoji, Icon, isEmojiName, PetNewsBubble, ProgressBar, radius, space, Tap, Text } from '@dukbune/ui';
import { usePetNews, useToday } from '../app/today';
import { useClock } from '../app/api';
import { useAffection, usePet, usePlay, useWallet } from '../app/server';
import { useFeedBatch } from '../home/useFeedBatch';

const roomHeight = 260;
const petEmojiSize = 150;
const mealChipHeight = 40;
const mealDotSize = 8;
const hearts = 5;
const actionHeight = 96;
/** 쓰다듬기 하트가 떠 있는 시간 */
const heartMs = 900;

/**
 * 펫 방 (시안 Pet). Flutter: pet/presentation/pet_screen.dart
 * 1차 미니앱 범위: 밥 시간 · 방(성장 단계·배부름·쓰다듬기) · 애정도(놀아주기) · 먹이 주기 · 다 키우면 받는 기프티콘.
 * 빠진 것: 펫 오늘 소식, 오늘 할 일, 걸음 보상(앱만), 꾸미기·도감·우리 아이 액자(2차), 다음 친구 데려오기
 */
export function PetScreen() {
  const clock = useClock();
  const now = clock();
  const pet = usePet();
  const wallet = useWallet();
  const affection = useAffection();
  const play = usePlay();
  const food = wallet.data?.food ?? 0;
  const feeder = useFeedBatch(food);
  const [notice, setNotice] = useState<string | null>(null);
  const petNews = usePetNews(useToday());

  const info = speciesInfo((pet.data?.species as 'dog' | 'cat' | 'duck' | undefined) ?? 'dog');
  const totalFed = (pet.data?.totalFed ?? 0) + feeder.pending;
  const growth = petGrowth(totalFed);
  const lastFedAt = feeder.pending > 0 ? now : (pet.data?.lastFedAt ?? null);
  const fedMeals = mealsFedToday([...(wallet.data?.feedTimesToday ?? []), ...(feeder.pending > 0 ? [now] : [])], now);
  const current = mealAt(now)?.id ?? null;
  const record = affection.data ?? emptyAffection;
  const level = affectionLevel(record.points);
  const playsLeft = affectionPlaysLeft(record, now);

  const feed = () => {
    if (!feeder.feedOnce()) setNotice(`먹이가 없어요. 광고 하나 보면 먹이 ${adFood}개가 생겨요`);
    else setNotice(null);
  };
  const onPlay = () => {
    if (playsLeft <= 0) {
      setNotice('오늘은 충분히 놀았어요. 내일 또 놀아요');
      return;
    }
    play.mutate(undefined, {
      onSuccess: (r) => {
        const after = affectionLevel(r.points);
        setNotice(after.level > level.level ? `${info.petName}와 ${after.title} 사이가 됐어요` : `${info.petName}가 좋아해요 · 애정도 +1`);
      },
      onError: (e) => setNotice(rejectReason(e) === 'no_plays_left' ? '오늘은 충분히 놀았어요. 내일 또 놀아요' : '잠시 뒤 다시 놀아 주세요'),
    });
  };

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.surface }} testID="pet">
      <View style={{ backgroundColor: colors.bg, paddingHorizontal: space.s16, paddingTop: space.s20, paddingBottom: space.s24, gap: space.s12 }}>
        <Text size="headline2" weight="heavy" accessibilityRole="header">
          내 펫의 방
        </Text>

        {/* 밥 시간 3칸: 먹은 끼니는 채우고 지금 끼니는 테두리 */}
        <View style={{ flexDirection: 'row', gap: space.s8 }}>
          {meals.map((m) => {
            const fed = fedMeals.has(m.id);
            const isNow = m.id === current;
            return (
              <View
                key={m.id}
                accessible
                accessibilityLabel={`${m.label}밥 ${fed ? '먹었어요' : isNow ? '지금 밥 시간' : '아직'}`}
                style={{
                  flex: 1,
                  height: mealChipHeight,
                  borderRadius: radius.button,
                  backgroundColor: fed ? colors.primaryTint : colors.surface,
                  borderWidth: isNow ? 2 : 1,
                  borderColor: isNow && !fed ? colors.primary : colors.line,
                  flexDirection: 'row',
                  alignItems: 'center',
                  justifyContent: 'center',
                }}
              >
                <View style={{ width: mealDotSize, height: mealDotSize, borderRadius: radius.pill, backgroundColor: fed ? colors.primary : colors.line }} />
                <Text size="label" weight="bold" color={fed || isNow ? 'primaryStrong' : 'sub'} style={{ marginLeft: space.s6 }}>
                  {m.label}
                </Text>
              </View>
            );
          })}
        </View>

        {petNews ? <PetNewsBubble face={info.face} line={petNews} petName={info.petName} /> : null}

        <Room
          emoji={info.body}
          name={info.petName}
          stage={growth.stage}
          stageName={growth.stageName}
          stageProgress={growth.stageProgress}
          foodLeft={growth.grown ? null : growth.foodToNextStage}
          hunger={feeder.pending > 0 ? '냠냠!' : hungerLabels[hungerAt(lastFedAt, now)]}
        />

        {/* 애정도: 먹이 성장(주황)과 구분되는 분홍 하트 */}
        <View style={{ backgroundColor: colors.surface, borderRadius: radius.card, padding: space.s16, flexDirection: 'row', alignItems: 'center' }}>
          <View
            style={{ flex: 1 }}
            accessible
            accessibilityLabel={`애정도 ${level.level}레벨 ${level.title}, ${level.maxLevel ? '최고 레벨' : `다음 레벨까지 ${level.toNext}`}`}
          >
            <View style={{ flexDirection: 'row', gap: space.s2 }}>
              {Array.from({ length: hearts }, (_, i) => (
                <Icon key={i} name="heart" size="sm" color={i < level.level ? 'affection' : 'line'} filled />
              ))}
            </View>
            <Text size="label" weight="heavy" style={{ marginTop: space.s4 }}>
              {`애정도 Lv.${level.level} ${level.title}`}
            </Text>
          </View>
          <Tap
            onPress={play.isPending ? undefined : onPlay}
            testID="pet-play"
            accessibilityLabel={playsLeft > 0 ? `놀아주기 ${playsLeft}/${affectionDailyPlays}` : '내일 또 놀아요'}
            style={{ height: 40, paddingHorizontal: space.s14, borderRadius: radius.chip, backgroundColor: playsLeft > 0 ? colors.affectionTint : colors.bg, justifyContent: 'center' }}
          >
            <Text size="label" weight="bold" color={playsLeft > 0 ? 'affection' : 'sub'}>
              {playsLeft > 0 ? `놀아주기 ${playsLeft}/${affectionDailyPlays}` : '내일 또 놀아요'}
            </Text>
          </Tap>
        </View>

        {notice ? (
          <View style={{ padding: space.s14, backgroundColor: colors.inverse, borderRadius: radius.tile }}>
            <Text weight="semibold" color="onPrimary" accessibilityLiveRegion="polite">
              {notice}
            </Text>
          </View>
        ) : null}

        <Tap
          onPress={feed}
          testID="pet-feed"
          accessibilityLabel={`먹이 주기, ${food - feeder.pending > 0 ? `${formatNumber(food - feeder.pending)}개 남음` : '먹이 없음'}`}
          style={{ height: actionHeight, borderRadius: radius.buttonLg, backgroundColor: colors.primary, alignItems: 'center', justifyContent: 'center' }}
        >
          <Text size="subtitle" weight="heavy" color="onPrimary">
            먹이 주기
          </Text>
          <Text size="caption2" weight="bold" color="onPrimarySub" style={{ marginTop: space.s2 }}>
            {food - feeder.pending > 0 ? `${formatNumber(food - feeder.pending)}개 남음` : '먹이 없음'}
          </Text>
        </Tap>
      </View>

      {/* 다 키우면 받는 기프티콘 */}
      <View style={{ margin: space.s16, marginTop: space.s24, padding: space.cardPad, borderRadius: radius.cardLg, borderWidth: 1, borderColor: colors.line }}>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <Emoji name="wrapped-gift" size={44} />
          <View style={{ marginLeft: space.s12, flex: 1 }}>
            <Text size="caption" color="sub">
              {growth.grown ? '다 키웠어요' : '다 키우면'}
            </Text>
            <Text size="subtitle" weight="heavy">{`${formatNumber(petGiftWon)}원 기프티콘`}</Text>
          </View>
        </View>
        <View style={{ marginTop: space.s12 }}>
          <ProgressBar value={totalFed / (totalFed + growth.foodToGrow || 1)} />
        </View>
        <Text size="caption" color="sub" style={{ marginTop: space.s8 }}>
          {growth.grown ? '기프티콘은 교환이 열리면 보내 드려요' : `먹이 ${formatNumber(growth.foodToGrow)}개 더, 매일 오면 약 ${growth.daysToFullyGrown}일`}
        </Text>
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', marginTop: space.s16, paddingTop: space.s12, borderTopWidth: 1, borderTopColor: colors.line }}>
          <Text size="caption" weight="bold">
            오늘 먹인 양
          </Text>
          <Text size="subtitle" weight="heavy">{`${formatNumber((wallet.data?.fedToday ?? 0) + feeder.pending)}개`}</Text>
        </View>
      </View>
    </ScrollView>
  );
}

/** 펫 방. 펫을 누르면 쓰다듬기 하트가 뜬다 (기획서 P0-5, 보상 없음) */
function Room({
  emoji,
  name,
  stage,
  stageName,
  stageProgress,
  foodLeft,
  hunger,
}: {
  emoji: string;
  name: string;
  stage: number;
  stageName: string;
  stageProgress: number;
  foodLeft: number | null;
  hunger: string;
}) {
  const heart = useRef(new Animated.Value(0)).current;
  const pat = () => {
    heart.setValue(1);
    Animated.timing(heart, { toValue: 0, duration: heartMs, useNativeDriver: true }).start();
  };
  return (
    <View style={{ height: roomHeight, borderRadius: radius.cardLg, overflow: 'hidden', backgroundColor: colors.tileSky }}>
      <View style={{ position: 'absolute', left: 0, right: 0, bottom: 0, height: 90, backgroundColor: colors.roomFloor, borderTopWidth: 3, borderTopColor: colors.roomFloorEdge }} />
      <View style={{ position: 'absolute', left: space.s16, right: space.s16, top: space.s14, flexDirection: 'row', alignItems: 'flex-start' }}>
        <View style={{ flex: 1, backgroundColor: colors.surfaceTranslucent, borderRadius: radius.tile, padding: space.s10 }}>
          <Text size="label" weight="bold">{`${stage}단계 ${stageName}`}</Text>
          <View style={{ marginTop: space.s6 }}>
            <ProgressBar value={stageProgress} height={6} trackColor="line" />
          </View>
          <Text size="caption" color="sub" style={{ marginTop: space.s4 }}>
            {foodLeft === null ? '다 자랐어요' : `${formatNumber(foodLeft)}개 더`}
          </Text>
        </View>
        <View style={{ marginLeft: space.s8, backgroundColor: colors.surfaceTranslucent, borderRadius: radius.tile, paddingHorizontal: space.s10, paddingVertical: space.s8 }}>
          <Text size="caption" color="sub">
            배부름
          </Text>
          <Text size="label" weight="bold" accessibilityLiveRegion="polite">
            {hunger}
          </Text>
        </View>
      </View>
      <View style={{ position: 'absolute', left: 0, right: 0, bottom: space.s20, alignItems: 'center' }}>
        <Tap onPress={pat} accessibilityLabel={`${name} 쓰다듬기`} accessibilityRole="button">
          {isEmojiName(emoji) ? <Emoji name={emoji} size={petEmojiSize} /> : null}
        </Tap>
        <Animated.View
          pointerEvents="none"
          style={{ position: 'absolute', top: -10, opacity: heart, transform: [{ translateY: heart.interpolate({ inputRange: [0, 1], outputRange: [-24, 0] }) }] }}
        >
          <Icon name="heart" size="xxl" color="affection" filled />
        </Animated.View>
      </View>
    </View>
  );
}
