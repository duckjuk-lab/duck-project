import { useState } from 'react';
import { View } from 'react-native';
import { adShortLabel, deliveryBusinessDays, formatPoint, josa } from '@dukbune/core';
import { ConfirmSheet, EmojiTile, FlowScaffold, Icon, PrimaryCta, SmallPrimaryButton, SubtleButton, Tap, Text, TitleSub, colors, radius, showComingSoon, showToast, size, space, stroke, type ColorName } from '@dukbune/ui';
import { useClock } from '../app/api';
import { useRewardHaptic } from '../app/haptics';
import { routes, useNavigator } from '../app/navigation';
import { useSamplePost, useWallet } from '../app/server';
import { useGoTab } from '../app/tabs';
import { OfferDetailSheet, OfferRow } from '../benefit/OfferSheets';
import { useSnackAd } from '../rewards/useSnackAd';
import { productById } from '../sample/catalog';
import { offerToCover, type Offer } from '../sample/offers';
import { useSample, useSampleActions } from '../sample/store';

const productTileSize = 88;
const productEmojiSize = 56;
const sheetEmojiSize = 46;
/** 첫 교환 본인인증 순서 */
const verifySteps = ['이름·생년월일·통신사·휴대폰 번호 입력', '문자로 온 인증번호 입력', '확인되면 바로 교환 신청'];

/** 포인트로 상품 교환. Flutter: redemption/presentation/exchange_screen.dart */
export function ExchangeScreen() {
  const nav = useNavigator();
  const post = useSamplePost();
  const clock = useClock();
  const actions = useSampleActions();
  const points = useWallet().data?.points ?? 0;
  const product = productById(useSample((s) => s.productId));
  const verified = useSample((s) => s.verified);
  const gate = useSample((s) => s.gate);
  const isGoal = useSample((s) => s.goalProductId) === product.id;
  const [asking, setAsking] = useState(false);
  const haptic = useRewardHaptic();
  const [busy, setBusy] = useState(false);
  const price = formatPoint(product.price);
  const after = points - product.price;
  const enough = after >= 0;
  const needAds = enough && gate.gate === 'needAds' ? gate.adsNeeded : 0;
  const closedToday = gate.gate === 'closedToday';

  // 본인인증은 인증 연동 때 붙인다. 지금은 바로 교환 신청
  const exchange = async () => {
    if (busy) return;
    if (!post) return showComingSoon();
    setBusy(true);
    try {
      await post(-product.price, 'redeem', product.name);
      const by = actions.exchange(product, clock()).deliverBy;
      haptic();
      showToast(`${by.getMonth() + 1}월 ${by.getDate()}일까지 기프티콘함으로 보내 드려요`);
      nav.back();
      nav.push(routes.coupons);
    } catch {
      showToast('교환하지 못했어요. 잠시 뒤 다시 해 주세요');
    } finally {
      setBusy(false);
    }
  };
  const toggleGoal = () => {
    actions.setGoal(isGoal ? null : product.id);
    if (!isGoal) showToast('목표로 정했어요. 홈에서 얼마나 모였는지 보여 드려요');
  };
  const cta = !enough ? `${formatPoint(-after)} 더 모아야 해요` : needAds ? `광고 ${needAds}번 더 보면 교환할 수 있어요` : verified ? '교환하기' : '본인인증하고 교환하기';

  return (
    <FlowScaffold
      title="교환하기"
      onLeading={nav.back}
      bottom={
        <View>
          {/* 지금 못 바꾸는 상품은 목표로 정해 두면 홈에서 진행을 보여 준다 */}
          <SubtleButton label={isGoal ? '목표에서 빼기' : '목표로 정하기'} onPress={toggleGoal} />
          <View style={{ height: space.s8 }} />
          <PrimaryCta label={cta} testID="exchange" onPress={enough && !needAds && !busy ? () => setAsking(true) : null} />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s20 }}>
        <View style={{ flexDirection: 'row', alignItems: 'center' }}>
          <EmojiTile name={product.emoji} color={product.tile} tileSize={productTileSize} emojiSize={productEmojiSize} tileRadius={radius.cardSm} />
          <View style={{ flex: 1, marginLeft: space.s16 }}>
            <Text size="label" color="sub">
              {product.category}
            </Text>
            <Text size="title4" weight="heavy" keepAll style={{ marginTop: space.s2 }}>
              {product.name}
            </Text>
            <Text size="title3" weight="heavy" style={{ marginTop: space.s4 }}>
              {price}
            </Text>
          </View>
        </View>
        <View style={{ marginTop: space.s24, paddingHorizontal: space.s18, paddingVertical: space.s4, borderRadius: radius.cardSm, backgroundColor: colors.bg }}>
          <BalanceRow label="지금 내 포인트" value={formatPoint(points)} />
          <BalanceRow label="쓸 포인트" value={`−${price}`} color="primaryStrong" />
          <BalanceRow label="교환하고 남는 포인트" value={enough ? formatPoint(after) : '부족해요'} color={enough ? 'ink' : 'danger'} last />
        </View>
        {!enough ? <Shortage shortage={-after} /> : null}
        {needAds ? <NeedAds count={needAds} /> : null}
        {closedToday ? (
          <View style={{ marginTop: space.s12, padding: space.s16, borderRadius: radius.tile, backgroundColor: colors.bg }}>
            <TitleSub title="오늘 교환 신청이 많아요" sub="신청은 지금 받고, 내일 순서대로 처리해요." titleWeight="heavy" />
          </View>
        ) : null}
        <Text size="label" color="sub" keepAll style={{ marginTop: space.s12 }}>
          1P는 1원이에요. 최소 교환 단위 없이 상품 가격만큼 모이면 바로 바꿀 수 있어요.
        </Text>
        {!verified ? (
          <View style={{ marginTop: space.s20, padding: space.s18, borderRadius: radius.cardSm, borderWidth: stroke.line, borderColor: colors.borderSoft }}>
            <View style={{ flexDirection: 'row', alignItems: 'center' }}>
              <Icon name="check" size="sm" color="primary" strokeWidth="bold" />
              <Text size="bodyLarge" weight="heavy" keepAll style={{ flex: 1, marginLeft: space.s8 }}>
                처음 교환이라 본인인증이 필요해요
              </Text>
            </View>
            <Text size="label" color="sub" leading="normal" keepAll style={{ marginTop: space.s8 }}>
              휴대폰 본인인증은 첫 교환 때 한 번만 해요. 한 사람은 한 기기에서 한 계정만 쓸 수 있어요.
            </Text>
            <View style={{ marginTop: space.s12, gap: space.s4 }}>
              {verifySteps.map((step, i) => (
                <Text key={step} size="label" weight="semibold" keepAll>{`${i + 1}. ${step}`}</Text>
              ))}
            </View>
            <Text size="label" weight="bold" color="primaryStrong" keepAll style={{ marginTop: space.s8 }}>
              1분쯤 걸려요. 인증 정보는 본인 확인과 중복 가입 확인에만 써요.
            </Text>
          </View>
        ) : null}
      </View>
      <ConfirmSheet
        visible={asking}
        onClose={() => setAsking(false)}
        leading={<EmojiTile name={product.emoji} color={product.tile} tileSize={size.listThumb} emojiSize={sheetEmojiSize} tileRadius={radius.tile} />}
        title={`${price}로\n${josa(product.name, '를', '을')} 받을까요?`}
        message={closedToday ? '포인트는 바로 빠지고, 신청은 내일 순서대로 처리해요.' : `포인트는 바로 빠지고, ${deliveryBusinessDays}영업일 안에 기프티콘함으로 보내 드려요.`}
        confirmLabel="교환하기"
        onConfirm={() => void exchange()}
      />
    </FlowScaffold>
  );
}

function BalanceRow({ label, value, color = 'ink', last }: { label: string; value: string; color?: ColorName; last?: boolean }) {
  return (
    <View accessible accessibilityLabel={`${label} ${value}`} style={{ flexDirection: 'row', paddingVertical: space.s14, borderBottomWidth: last ? 0 : stroke.line, borderBottomColor: colors.borderSoft }}>
      <Text size="bodyLarge" color="sub" style={{ flex: 1 }}>
        {label}
      </Text>
      <Text size="bodyLarge" weight="bold" color={color}>
        {value}
      </Text>
    </View>
  );
}

/** 포인트는 됐는데 광고가 모자랄 때. 탓하는 말투 없이 이유 한 줄 */
function NeedAds({ count }: { count: number }) {
  const nav = useNavigator();
  const ad = useSnackAd();
  return (
    <View style={{ marginTop: space.s12, padding: space.s16, borderRadius: radius.tile, backgroundColor: colors.primaryTint }}>
      <TitleSub title={`포인트는 다 모였어요! 광고 ${count}번만 더 보면 바꿀 수 있어요`} sub="광고를 봐 주신 만큼 기프티콘을 드릴 수 있어요. 모두에게 공정하게 나누기 위한 규칙이에요" titleWeight="heavy" />
      <View style={{ flexDirection: 'row', alignItems: 'center', gap: space.s8, marginTop: space.s12 }}>
        {ad.available ? (
          <View style={{ flex: 1 }}>
            <SmallPrimaryButton label={adShortLabel} onPress={ad.watch} testID="need-ads-watch" />
          </View>
        ) : null}
        <View style={{ flex: 1 }}>
          <SubtleButton label="충전소 가기" onPress={() => nav.push(routes.pointStation)} />
        </View>
      </View>
    </View>
  );
}

/** 포인트가 모자랄 때: 충전소 미션 하나로 채울 수 있으면 그 미션을 바로 보여 준다 */
function Shortage({ shortage }: { shortage: number }) {
  const nav = useNavigator();
  const goTab = useGoTab();
  const participations = useSample((s) => s.participations);
  const offers = useSample((s) => s.offers);
  const offer = offerToCover(offers, participations, shortage);
  const [open, setOpen] = useState<Offer | null>(null);
  return (
    <View style={{ marginTop: space.s12, paddingHorizontal: space.s16, paddingTop: space.s16, paddingBottom: space.s4, borderRadius: radius.tile, backgroundColor: colors.primaryTint }}>
      <TitleSub title={`${formatPoint(shortage)}가 모자라요`} sub={offer ? '충전소 미션 하나면 바로 채울 수 있어요' : '충전소 미션으로 빠르게 모아 보세요'} titleWeight="heavy" />
      {offer ? (
        <View style={{ marginTop: space.s12, paddingHorizontal: space.s14, borderRadius: radius.tileSm, backgroundColor: colors.surface }}>
          <OfferRow offer={offer} onPress={() => setOpen(offer)} showDivider={false} />
        </View>
      ) : null}
      <View style={{ flexDirection: 'row', flexWrap: 'wrap', columnGap: space.s12, marginTop: space.s4 }}>
        <TintLink label="충전소 더보기" onPress={() => nav.push(routes.pointStation)} />
        <TintLink label="출석·광고로 모으기" onPress={() => goTab('benefit')} />
      </View>
      <OfferDetailSheet offer={open} onClose={() => setOpen(null)} />
    </View>
  );
}

const TintLink = ({ label, onPress }: { label: string; onPress: () => void }) => (
  <Tap onPress={onPress} accessibilityLabel={label} style={{ minHeight: size.iconButton, paddingHorizontal: space.s4, justifyContent: 'center' }}>
    <Text size="label" weight="heavy" color="primaryStrong">
      {label}
    </Text>
  </Tap>
);
