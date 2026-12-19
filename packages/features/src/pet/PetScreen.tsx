import { useRef, useState } from 'react';
import { Animated, ScrollView, View } from 'react-native';
import {
  affectionDailyPlays,
  affectionLevel,
  affectionPlaysLeft,
  emptyAffection,
  formatNumber,
  hungerAt,
  hungerLabels,
  josa,
  mealAt,
  meals,
  mealsFedToday,
  petGiftWon,
  type PetSpecies,
  petGrowth,
  speciesInfo,
} from '@dukbune/core';
import { rejectReason } from '@dukbune/api';
import { announce, Art, Card, colors, Icon, PetArt, PrimaryCta, ProgressBar, radius, space, Tap, Text, TitleSub } from '@dukbune/ui';
import { usePetNews, useToday } from '../app/today';
import { useClock } from '../app/api';
import { loadOf, LoadView } from '../app/load';
import { routes, useNavigator } from '../app/navigation';
import { useTabs } from '../app/tabs';
import { useAffection, usePet, usePlay, useWallet } from '../app/server';
import { useFeedBatch } from '../home/useFeedBatch';
import { RoomScene } from './RoomScene';

const roomHeight = 300;
const petArtSize = 168;
const hearts = 5;
const mealMarkSize = 18;
/** 쓰다듬기 하트가 떠 있는 시간 */
const heartMs = 900;

/**
 * 펫 방 (시안 Pet). Flutter: pet/presentation/pet_screen.dart
 * 한 카드에 방 그림(소식·쓰다듬기)과 상태(배부름·성장·밥 시간·애정도·먹이 주기)를 묶는다. 아래에 다 키우면 받는 기프티콘.
 * 빠진 것: 오늘 할 일, 걸음 보상(앱만), 꾸미기·도감·우리 아이 액자(2차), 다음 친구 데려오기
 */
export function PetScreen() {
  const clock = useClock();
  const now = clock();
  const pet = usePet();
  const wallet = useWallet();
  const affection = useAffection();
  const play = usePlay();
  const food = wallet.data?.food ?? 0;
  const [notice, setNotice] = useState<string | null>(null);
  const feeder = useFeedBatch(food, () => setNotice('먹이를 주지 못했어요. 잠시 뒤 다시 해 주세요'));
  const petNews = usePetNews(useToday());
  const nav = useNavigator();
  const tabs = useTabs();

  const info = speciesInfo((pet.data?.species as 'dog' | 'cat' | 'duck' | undefined) ?? 'dog');
  const totalFed = (pet.data?.totalFed ?? 0) + feeder.pending;
  const growth = petGrowth(totalFed);
  const lastFedAt = feeder.pending > 0 ? now : (pet.data?.lastFedAt ?? null);
  const fedMeals = mealsFedToday([...(wallet.data?.feedTimesToday ?? []), ...(feeder.pending > 0 ? [now] : [])], now);
  const current = mealAt(now)?.id ?? null;
  const record = affection.data ?? emptyAffection;
  const level = affectionLevel(record.points);
  const playsLeft = affectionPlaysLeft(record, now);

  const foodLeft = Math.max(0, food - feeder.pending);
  // 방금 준 먹이를 보내는 동안은 버튼을 바꾸지 않는다 (연달아 누르다 다른 화면으로 넘어가지 않게)
  const needsFood = wallet.isSuccess && foodLeft === 0 && feeder.pending === 0;
  const feed = () => {
    setNotice(feeder.feedOnce() ? null : '먹이를 다 줬어요');
  };
  const gather = () => (tabs ? tabs.select('benefit') : nav.reset(routes.root));
  const onPlay = () => {
    if (playsLeft <= 0) {
      setNotice('오늘은 충분히 놀았어요. 내일 또 놀아요');
      return;
    }
    play.mutate(undefined, {
      onSuccess: (r) => {
        const after = affectionLevel(r.points);
        setNotice(after.level > level.level ? `${josa(info.petName, '와', '과')} ${after.title} 사이가 됐어요` : `${josa(info.petName, '가', '이')} 좋아해요 · 애정도 +1`);
      },
      onError: (e) => setNotice(rejectReason(e) === 'no_plays_left' ? '오늘은 충분히 놀았어요. 내일 또 놀아요' : '잠시 뒤 다시 놀아 주세요'),
    });
  };

  const load = loadOf(pet, wallet);
  if (load.state !== 'ready') return <LoadView load={load} />;

  return (
    <ScrollView style={{ flex: 1, backgroundColor: colors.bg }} contentContainerStyle={{ padding: space.s16, paddingBottom: space.s24, gap: space.s12 }} testID="pet">
      <Text size="headline" weight="bold" accessibilityRole="header" style={{ paddingTop: space.s4 }}>
        내 펫의 방
      </Text>

      <View style={{ backgroundColor: colors.surface, borderRadius: radius.cardLg, overflow: 'hidden' }}>
        <Room species={info.id} name={info.petName} news={petNews} />

        <View style={{ padding: space.cardPad }}>
          <View style={{ flexDirection: 'row', flexWrap: 'wrap', columnGap: space.s8, alignItems: 'flex-end' }}>
            <View style={{ flexGrow: 1 }}>
              <Text size="label" weight="semibold" color="primaryStrong">
                {info.petName}
              </Text>
              <Text size="headline" weight="bold" style={{ marginTop: space.s2 }} announce="change">
                {feeder.pending > 0 ? '냠냠!' : hungerLabels[hungerAt(lastFedAt, now)]}
              </Text>
            </View>
            <Text size="label" weight="semibold">{`${growth.stage}단계 ${growth.stageName}`}</Text>
          </View>
          <View style={{ marginTop: space.s12 }}>
            <ProgressBar value={growth.stageProgress} />
          </View>
          <Text size="caption" color="sub" style={{ marginTop: space.s8 }}>
            {growth.grown ? '다 자랐어요' : `다음 단계까지 먹이 ${formatNumber(growth.foodToNextStage)}개`}
          </Text>

          <View style={{ marginTop: space.s16 }}>
            {needsFood ? (
              <PrimaryCta inCard label="먹이 모으러 가기" onPress={gather} testID="pet-gather" />
            ) : (
              <PrimaryCta
                inCard
                label={`먹이 주기 · ${formatNumber(foodLeft)}개`}
                accessibilityLabel={`먹이 주기, ${formatNumber(foodLeft)}개 남음`}
                onPress={wallet.isSuccess ? feed : null}
                testID="pet-feed"
              />
            )}
          </View>
          {notice ? (
            <Text size="label" weight="semibold" color="primaryStrong" align="center" style={{ marginTop: space.s12 }} announce="show">
              {notice}
            </Text>
          ) : null}

          {/* 밥 시간: 먹은 끼니는 체크, 지금 끼니는 진한 글자 */}
          <View style={{ marginTop: space.s20, paddingTop: space.s16, borderTopWidth: 1, borderTopColor: colors.line, flexDirection: 'row', flexWrap: 'wrap', gap: space.s8, alignItems: 'center' }}>
            <Text weight="semibold" style={{ flexGrow: 1 }}>
              오늘 밥
            </Text>
            <View style={{ flexDirection: 'row', gap: space.s14 }}>
              {meals.map((m) => (
                <MealMark key={m.id} label={m.label} fed={fedMeals.has(m.id)} isNow={m.id === current} />
              ))}
            </View>
          </View>

          {/* 애정도: 먹이 성장(주황)과 구분되는 분홍 하트 */}
          <View style={{ marginTop: space.s16, paddingTop: space.s16, borderTopWidth: 1, borderTopColor: colors.line, flexDirection: 'row', flexWrap: 'wrap', gap: space.s8, alignItems: 'center' }}>
            <View
              style={{ flexGrow: 1 }}
              accessible
              accessibilityLabel={`애정도 ${level.level}레벨 ${level.title}, ${level.maxLevel ? '최고 레벨' : `다음 레벨까지 ${level.toNext} 남았어요`}`}
            >
              <Text weight="semibold">{`애정도 ${level.title}`}</Text>
              <View style={{ flexDirection: 'row', gap: space.s2, marginTop: space.s4 }}>
                {Array.from({ length: hearts }, (_, i) => (
                  <Icon key={i} name="heart" size="xs" color={i < level.level ? 'affection' : 'border'} filled />
                ))}
              </View>
            </View>
            <Tap
              onPress={play.isPending ? undefined : onPlay}
              testID="pet-play"
              accessibilityLabel={playsLeft > 0 ? `놀아주기 ${playsLeft}/${affectionDailyPlays}` : '내일 또 놀아요'}
              hitSlop={space.s4}
              style={{ minHeight: 40, paddingVertical: space.s8, paddingHorizontal: space.s14, borderRadius: radius.chip, backgroundColor: playsLeft > 0 ? colors.affectionTint : colors.bg, justifyContent: 'center' }}
            >
              <Text size="label" weight="bold" color={playsLeft > 0 ? 'wrongText' : 'sub'}>
                {playsLeft > 0 ? `놀아주기 ${playsLeft}/${affectionDailyPlays}` : '내일 또 놀아요'}
              </Text>
            </Tap>
          </View>
        </View>
      </View>

      {/* 다 키우면 받는 기프티콘 */}
      <Card>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <Art name="gift" size={40} />
          <View style={{ marginLeft: space.s12, flex: 1 }}>
            <TitleSub
              title={`${growth.grown ? '다 키웠어요!' : '다 키우면'} ${formatNumber(petGiftWon)}원 기프티콘`}
              sub={growth.grown ? '기프티콘은 교환이 열리면 보내 드려요' : `먹이 ${formatNumber(growth.foodToGrow)}개 더, 매일 오면 약 ${growth.daysToFullyGrown}일`}
            />
          </View>
        </View>
        <View style={{ marginTop: space.s14 }}>
          <ProgressBar value={totalFed / (totalFed + growth.foodToGrow || 1)} height={6} />
        </View>
        <Text size="caption" color="sub" style={{ marginTop: space.s8 }}>
          {`오늘 먹인 양 ${formatNumber((wallet.data?.fedToday ?? 0) + feeder.pending)}개`}
        </Text>
      </Card>
    </ScrollView>
  );
}

/** 끼니 하나: 작은 동그라미 + 이름 */
function MealMark({ label, fed, isNow }: { label: string; fed: boolean; isNow: boolean }) {
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center' }} accessible accessibilityLabel={`${label}밥 ${fed ? '먹었어요' : isNow ? '지금 밥 시간' : '아직'}`}>
      <View
        style={{
          width: mealMarkSize,
          height: mealMarkSize,
          borderRadius: radius.pill,
          alignItems: 'center',
          justifyContent: 'center',
          backgroundColor: fed ? colors.primary : colors.surface,
          borderWidth: fed ? 0 : 2,
          borderColor: isNow ? colors.primary : colors.border,
        }}
      >
        {fed ? <Icon name="check" size={12} color="onPrimary" strokeWidth="heavy" /> : null}
      </View>
      <Text size="label" weight={isNow ? 'bold' : 'regular'} color={isNow ? 'primaryStrong' : 'sub'} style={{ marginLeft: space.s4 }}>
        {label}
      </Text>
    </View>
  );
}

/** 펫 방 그림. 펫을 누르면 쓰다듬기 하트가 뜬다 (기획서 P0-5, 보상 없음) */
function Room({ species, name, news }: { species: PetSpecies; name: string; news: string | null }) {
  const heart = useRef(new Animated.Value(0)).current;
  const pat = () => {
    announce(`${josa(name, '가', '이')} 좋아해요`);
    heart.setValue(1);
    Animated.timing(heart, { toValue: 0, duration: heartMs, useNativeDriver: true }).start();
  };
  return (
    <View style={{ height: roomHeight }}>
      <View style={{ position: 'absolute', left: 0, right: 0, top: 0, bottom: 0 }} pointerEvents="none">
        <RoomScene />
      </View>
      {news ? (
        <View style={{ alignItems: 'center', paddingTop: space.s16, paddingHorizontal: space.s20 }}>
          <View accessible accessibilityLabel={`${name}의 오늘 소식: ${news}`} style={{ paddingHorizontal: space.s14, paddingVertical: space.s10, backgroundColor: colors.surface, borderRadius: radius.bubble }}>
            <Text size="label" weight="semibold" leading="normal" align="center" keepAll testID="pet-news">
              {news}
            </Text>
          </View>
        </View>
      ) : null}
      <View style={{ position: 'absolute', left: 0, right: 0, bottom: space.s24, alignItems: 'center' }} pointerEvents="box-none">
        <Tap onPress={pat} accessibilityLabel={`${name} 쓰다듬기`}>
          <PetArt species={species} size={petArtSize} />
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
