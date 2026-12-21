import { useEffect, useState } from 'react';
import { ScrollView, View } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { adDailyLimit, attendanceCycle, attendanceGiftPoints, attendancePoints, formatNumber, formatPoint, quizDone, quizFood, quizPoints, type QuizKind } from '@dukbune/core';
import { FitBox,
  AdBannerSlot,
  AttendanceStamp,
  Badge,
  Emoji,
  EmojiCircle,
  EmojiTile,
  GrayWideButton,
  Icon,
  MascotBubble,
  SectionHeader,
  StampRow,
  Tap,
  Text,
  TitleSub,
  colors,
  radius,
  OnPrimaryChip,
  isLargeText,
  space,
  type ColorName,
  type EmojiName,
} from '@dukbune/ui';
import { LoadView, loadOf } from '../app/load';
import { routes, useNavigator } from '../app/navigation';
import { useQuiz } from '../app/quiz';
import { useAttendance, useWallet } from '../app/server';
import { useSnackAd } from '../rewards/useSnackAd';
import { partnerProducts } from '../sample/catalog';
import { offerPreviewCount, sampleOffers, visibleOffers, type Offer } from '../sample/offers';
import { useSample } from '../sample/store';
import { useOpenProduct } from '../sample/useOpenProduct';
import { OfferDetailSheet, OfferRow } from './OfferSheets';
import { useAttendanceFlow } from './useAttendanceFlow';

const adButtonHeight = 44;
const quizDoneCircle = 32;
const quizEmojiSize = 36;
const productEmojiSize = 84;
const cashbackCircle = 68;
const cashbackEmojiSize = 40;

/** 광고·퀴즈 카드 줄 높이 (글자를 크게 하면 함께 늘어난다) */
const missionRowHeight = 268;
const stampSize = 38;
const productTileSize = 140;

/** 혜택 탭. Flutter: benefit/presentation/benefit_screen.dart */
export function BenefitScreen() {
  const load = loadOf(useAttendance(), useWallet());
  return (
    <SafeAreaView edges={['top']} style={{ flex: 1, backgroundColor: colors.bg }}>
      <ScrollView testID="benefit" style={{ flex: 1, backgroundColor: colors.surface }} contentContainerStyle={{ flexGrow: 1 }}>
        {load.state === 'ready' ? <Content /> : <LoadView load={load} />}
      </ScrollView>
    </SafeAreaView>
  );
}

function Content() {
  const nav = useNavigator();
  const ad = useSnackAd();
  const daily = quizDone(useQuiz('daily').state);
  const brand = quizDone(useQuiz('brand').state);
  const message = !daily ? `퀴즈 하나 풀면 먹이가 ${quizFood}개 생겨요` : !brand ? `브랜드 퀴즈도 풀면 먹이 ${quizFood}개를 더 받아요` : '오늘 퀴즈는 다 풀었어요. 내일 또 만나요!';
  // 글자를 크게 쓰면 반쪽 칸에 다 안 들어가서 위아래로 놓는다
  const row = ad.available && !isLargeText();
  return (
    <>
      <View style={{ backgroundColor: colors.bg, paddingHorizontal: space.s16, paddingTop: space.s20, paddingBottom: space.s24 }}>
        <Text size="headline2" weight="heavy" accessibilityRole="header">
          혜택
        </Text>
        <View style={{ flexDirection: 'row', marginVertical: space.s14 }}>
          <MascotBubble message={message} />
        </View>
        <View style={{ flexDirection: row ? 'row' : 'column', gap: space.s12, minHeight: row ? missionRowHeight : undefined }}>
          {ad.available ? <AdTile ad={ad} fill={row} /> : null}
          <View style={{ flex: row ? 1 : undefined, gap: space.s12 }}>
            <QuizTile kind="daily" title="오늘의 퀴즈" sub={`정답이면 ${quizPoints}P + 먹이 ${quizFood}개`} emoji="red-question-mark" />
            {/* 광고주가 낸 문제라 광고임을 밝힌다 (기획서 S12) */}
            <QuizTile kind="brand" title="브랜드 퀴즈" sub={`정답이면 ${quizPoints}P + 먹이 ${quizFood}개`} emoji="ticket" sponsored />
          </View>
        </View>
        <View style={{ height: space.s12 }} />
        <AttendanceCard />
      </View>
      <View style={{ paddingHorizontal: space.s16, paddingTop: space.s32 }}>
        <PointStation />
        <View style={{ height: space.sectionGap }} />
        <SectionHeader title="포인트로 바로 사는 제휴 상품" onPress={() => nav.push(routes.products)} />
      </View>
      <PartnerProducts />
      <View style={{ paddingHorizontal: space.s16, paddingTop: space.sectionGap, paddingBottom: space.s40 }}>
        <SectionHeader title="덕분에 거쳐서 쇼핑하면 적립" />
        <View style={{ height: space.s18 }} />
        <Cashback />
      </View>
      <AdBannerSlot />
    </>
  );
}

/** 광고 보고 포인트 받기. 다음 시청까지 남은 시간을 1초마다 갱신한다 */
function AdTile({ ad, fill }: { ad: ReturnType<typeof useSnackAd>; fill: boolean }) {
  const [, tick] = useState(0);
  const waiting = ad.waitMs() > 0;
  useEffect(() => {
    if (!waiting) return;
    const t = setInterval(() => tick((n) => n + 1), 1000);
    return () => clearInterval(t);
  }, [waiting]);
  const left = Math.floor(ad.waitMs() / 1000);
  const ready = !ad.reachedLimit && left <= 0;
  // 못 보는 동안에는 버튼 자리에 언제 볼 수 있는지 적는다. 알려 준다고 약속하지는 않는다 (알림 기능이 아직 없다)
  const label = ad.reachedLimit ? '내일 또 볼 수 있어요' : ready ? '광고 보기' : `${left >= 60 ? `${Math.floor(left / 60)}분 ` : ''}${left % 60}초 뒤에`;
  return (
    <View style={{ flex: fill ? 1 : undefined, borderRadius: radius.cardLg, backgroundColor: colors.primary, paddingTop: space.s22, paddingBottom: space.s22, justifyContent: 'space-between' }}>
      <View style={{ paddingHorizontal: space.s20 }}>
        <Text size="headline3" weight="heavy" color="onPrimary" leading="tight">
          {'광고 보고\n포인트 받기'}
        </Text>
        <View style={{ marginTop: space.s10 }}>
          <OnPrimaryChip label={`오늘 ${ad.watched}/${adDailyLimit}번 봤어요`} />
        </View>
      </View>
      <View style={{ paddingHorizontal: space.s20, marginTop: space.s16 }}>
        <Tap onPress={ready ? ad.watch : null} accessibilityLabel={label} testID="benefit-ad" style={{ minHeight: adButtonHeight, paddingHorizontal: space.s6, borderRadius: radius.input, backgroundColor: ready ? colors.surface : colors.primaryStrong, alignItems: 'center', justifyContent: 'center' }}>
          <Text weight="heavy" color={ready ? 'primaryStrong' : 'onPrimary'} align="center" keepAll>
            {label}
          </Text>
        </Tap>
      </View>
    </View>
  );
}

function QuizTile({ kind, title, sub, emoji, sponsored }: { kind: QuizKind; title: string; sub: string; emoji: EmojiName; sponsored?: boolean }) {
  const nav = useNavigator();
  const solved = quizDone(useQuiz(kind).state);
  const line = solved ? '오늘 풀었어요' : sub;
  return (
    <Tap onPress={() => nav.push(kind === 'daily' ? routes.quiz : routes.brandQuiz)} accessibilityLabel={`${sponsored ? '광고, ' : ''}${title}, ${line}`} testID={`quiz-${kind}`} style={{ flex: 1, borderRadius: radius.cardLg, backgroundColor: colors.surface, paddingHorizontal: space.s18, paddingTop: space.s18, paddingBottom: sponsored ? space.s18 : space.s44 }}>
      <FitBox>
        <TitleSub title={title} sub={line} titleSize="title4" titleWeight="heavy" gap={space.s4} />
      </FitBox>
      {sponsored ? (
        <>
          <View style={{ flexGrow: 1, minHeight: space.s8 }} />
          <Badge label="광고" />
        </>
      ) : null}
      <View style={{ position: 'absolute', right: space.s12, bottom: space.s12 }}>
        {solved ? (
          <View style={{ width: quizDoneCircle, height: quizDoneCircle, borderRadius: radius.pill, backgroundColor: colors.primaryTint, alignItems: 'center', justifyContent: 'center' }}>
            <Icon name="check" size="sm" color="primary" strokeWidth="bold" />
          </View>
        ) : (
          <Emoji name={emoji} size={quizEmojiSize} />
        )}
      </View>
    </Tap>
  );
}

function AttendanceCard() {
  const { state } = useAttendance();
  const nav = useNavigator();
  const attend = useAttendanceFlow();
  const done = state.streak === 0 ? 0 : ((state.streak - 1) % attendanceCycle) + 1;
  const rule = `매일 ${attendancePoints}P, ${attendanceCycle}일째엔 ${attendanceGiftPoints}P 상자`;
  return (
    <>
      <Tap onPress={state.attendedToday ? () => nav.push(routes.attendance) : attend.start} accessibilityLabel={`출석체크, ${rule}, ${attendanceCycle}일 중 ${done}일 출석했어요`} testID="attendance-card" style={{ borderRadius: radius.cardLg, backgroundColor: colors.surface, padding: space.cardPad }}>
        <View style={{ flexDirection: 'row', alignItems: 'baseline', marginBottom: space.s16 }}>
          <Text size="title4" weight="heavy" style={{ flex: 1 }}>
            출석체크
          </Text>
          <View style={{ flex: 1, marginLeft: space.s8, alignItems: 'flex-start' }}>
            <Text size="label" color="sub" align="right" keepAll>
              {rule}
            </Text>
          </View>
        </View>
        <StampRow done={done} total={attendanceCycle}>
          {Array.from({ length: attendanceCycle }, (_, i) => i + 1).map((day) => {
            const gift = day === attendanceCycle;
            return (
              <View key={day} style={{ alignItems: 'center' }}>
                <AttendanceStamp size={stampSize} state={gift ? 'gift' : day <= done ? 'done' : 'upcoming'} label={`${attendancePoints}P`} />
                <Text size="caption2" weight={gift ? 'bold' : 'regular'} color={gift ? 'primaryStrong' : 'sub'} compact style={{ marginTop: space.s4 }}>{`${day}일`}</Text>
              </View>
            );
          })}
        </StampRow>
      </Tap>
      {attend.sheet}
    </>
  );
}

/** 포인트 충전소 (오퍼월). 포인트만 준다 */
function PointStation() {
  const nav = useNavigator();
  const joined = useSample((s) => s.participations);
  const [open, setOpen] = useState<Offer | null>(null);
  const preview = visibleOffers(sampleOffers, joined).slice(0, offerPreviewCount);
  return (
    <View>
      <Text size="headline3" weight="heavy" leading="tight" accessibilityRole="header">
        포인트 충전소
      </Text>
      <Text size="label" color="sub" keepAll style={{ marginTop: space.s4, marginBottom: space.s8 }}>
        앱 설치·회원가입 같은 미션을 하면 포인트를 받아요
      </Text>
      {preview.map((o, i) => (
        <OfferRow key={o.id} offer={o} onPress={() => setOpen(o)} showDivider={i < preview.length - 1} />
      ))}
      <View style={{ height: space.s8 }} />
      <GrayWideButton label="충전소 더보기" onPress={() => nav.push(routes.pointStation)} />
      <OfferDetailSheet offer={open} onClose={() => setOpen(null)} />
    </View>
  );
}

function PartnerProducts() {
  const open = useOpenProduct();
  return (
    <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ flexGrow: 0, marginTop: space.s16 }} contentContainerStyle={{ paddingHorizontal: space.s16, gap: space.s12 }}>
      {partnerProducts.map((p) => (
        <Tap plain key={p.id} onPress={() => open(p.id)} accessibilityLabel={`광고, ${p.name}, ${formatNumber(p.price)}포인트`} style={{ width: productTileSize }}>
          <EmojiTile name={p.emoji} color={p.tile} tileSize={productTileSize} emojiSize={productEmojiSize} tileRadius={radius.cardSm} />
          {/* 제휴 상품은 광고임을 밝힌다 */}
          <View style={{ position: 'absolute', left: space.s8, top: space.s8 }}>
            <Badge label="광고" background="surface" />
          </View>
          <Text weight="medium" numberOfLines={1} style={{ marginTop: space.s10 }}>
            {p.name.replace(/ T$/, '')}
          </Text>
          <Text size="title5" weight="heavy" style={{ marginTop: space.s2 }}>{formatPoint(p.price)}</Text>
        </Tap>
      ))}
    </ScrollView>
  );
}

const cashback: readonly { emoji: EmojiName; tile: ColorName; label: string; rate: number }[] = [
  { emoji: 'bone', tile: 'tileRose', label: '반려용품', rate: 5 },
  { emoji: 'hot-beverage', tile: 'tileLatte', label: '커피', rate: 3 },
  { emoji: 'convenience-store', tile: 'tilePowder', label: '편의점', rate: 2 },
  { emoji: 'airplane', tile: 'tileMint', label: '여행', rate: 6 },
];

function Cashback() {
  return (
    <View style={{ flexDirection: 'row' }}>
      {cashback.map((item) => (
        <View key={item.label} accessible accessibilityLabel={`${item.label}, 최대 ${item.rate}% 적립, 준비 중`} style={{ flex: 1, alignItems: 'center' }}>
          <EmojiCircle name={item.emoji} color={item.tile} circleSize={cashbackCircle} emojiSize={cashbackEmojiSize} />
          <Text weight="bold" align="center" style={{ marginTop: space.s8 }}>
            {item.label}
          </Text>
          <Text size="caption" weight="bold" color="primaryStrong">{`최대 ${item.rate}%`}</Text>
        </View>
      ))}
    </View>
  );
}
