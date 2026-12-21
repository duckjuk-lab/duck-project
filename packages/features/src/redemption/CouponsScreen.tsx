import { useState } from 'react';
import { View } from 'react-native';
import { couponDaysLeft, isExpired, isExpiringSoon, sortByExpiry } from '@dukbune/core';
import { ChipTabs, DividedRow, EmojiTile, EmptyState, FlowScaffold, SmallPrimaryButton, Text, TitleSub, colors, radius, size, space } from '@dukbune/ui';
import { useClock } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import type { Coupon, Delivery } from '../sample/catalog';
import { LoadView } from '../app/load';
import { useSampleStore } from '../sample/store';
import { useMyGifts } from './useMyGifts';

const deliveryTileSize = 44;
const deliveryEmojiSize = 30;
const couponEmojiSize = 44;

type CouponTab = 'usable' | 'used' | 'expired';
const ymd = (d: Date) => `${d.getFullYear()}.${d.getMonth() + 1}.${d.getDate()}`;

/** 기프티콘함: 교환한 기프티콘 목록. Flutter: redemption/presentation/coupons_screen.dart */
export function CouponsScreen() {
  const nav = useNavigator();
  const now = useClock()();
  const { coupons, deliveries, load } = useMyGifts();
  const [tab, setTab] = useState<CouponTab>('usable');
  const inTab = (c: Coupon, t: CouponTab) => (t === 'used' ? c.used : t === 'expired' ? isExpired(c, now) : !c.used && !isExpired(c, now));
  const filtered = coupons.filter((c) => inTab(c, tab));
  // 쓸 수 있는 것은 만료가 가까운 것부터
  const shown = tab === 'usable' ? sortByExpiry(filtered) : filtered;
  const usable = coupons.filter((c) => inTab(c, 'usable')).length;
  const items: readonly { id: CouponTab; label: string }[] = [
    { id: 'usable', label: usable > 0 ? `사용 가능 ${usable}` : '사용 가능' },
    { id: 'used', label: '사용 완료' },
    { id: 'expired', label: '만료' },
  ];

  return (
    <FlowScaffold title="기프티콘함" onLeading={nav.back}>
      <View style={{ paddingVertical: space.s8 }}>
        <ChipTabs items={items} value={tab} onChange={setTab} />
      </View>
      {load.state !== 'ready' ? <LoadView load={load} /> : null}
      {/* 교환했는데 아직 안 온 것: 맨 위 카드 */}
      {tab === 'usable' ? deliveries.map((d) => <DeliveryCard key={d.id} delivery={d} />) : null}
      {load.state !== 'ready' ? null : shown.length === 0 ? (
        tab === 'usable' ? (
          deliveries.length > 0 ? null : <EmptyState emoji="ticket" title="쓸 수 있는 기프티콘이 없어요" message="포인트로 교환하면 여기에 모여요" actionLabel="교환하러 가기" onAction={() => nav.push(routes.products)} />
        ) : (
          <EmptyState emoji="ticket" title={tab === 'used' ? '다 쓴 기프티콘이 없어요' : '만료된 기프티콘이 없어요'} />
        )
      ) : (
        <View style={{ paddingHorizontal: space.s20 }}>
          {shown.map((c, i) => (
            <CouponRow key={c.id} coupon={c} now={now} last={i === shown.length - 1} />
          ))}
        </View>
      )}
    </FlowScaffold>
  );
}

function CouponRow({ coupon: c, now, last }: { coupon: Coupon; now: Date; last: boolean }) {
  const nav = useNavigator();
  const store = useSampleStore();
  const over = c.used || isExpired(c, now);
  const soon = isExpiringSoon(c, now);
  const left = couponDaysLeft(c, now);
  const state = c.used ? '사용 완료' : over ? `만료됐어요 · ${ymd(c.validUntil)}` : `${ymd(c.validUntil)}까지`;
  return (
    <DividedRow
      onPress={() => {
        store.setState({ couponId: c.id });
        nav.push(routes.coupon);
      }}
      showDivider={!last}
      accessibilityLabel={[c.product.brand, c.product.name, soon ? (left === 0 ? '오늘까지' : `${left}일 남음`) : null, state].filter(Boolean).join(', ')}
    >
      <View style={{ flexDirection: 'row', alignItems: 'center', opacity: over ? 0.5 : 1 }}>
        <EmojiTile name={c.product.emoji} color={c.product.tile} tileSize={size.listThumb} emojiSize={couponEmojiSize} tileRadius={radius.button} />
        <View style={{ flex: 1, marginLeft: space.s16 }}>
          <Text size="label" color="sub">
            {c.product.brand}
          </Text>
          <Text size="subtitle" weight="semibold" keepAll style={{ marginVertical: space.s2 }}>
            {c.product.name}
          </Text>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: space.s6 }}>
            {soon ? (
              <View style={{ paddingHorizontal: space.s6, paddingVertical: space.s2, borderRadius: radius.pill, backgroundColor: colors.wrongTint }}>
                <Text size="caption2" weight="heavy" color="wrongText" compact>
                  {left === 0 ? 'D-DAY' : `D-${left}`}
                </Text>
              </View>
            ) : null}
            <Text size="label" weight="bold" color={over ? 'sub' : soon ? 'wrongText' : 'primaryStrong'} style={{ flexShrink: 1 }}>
              {state}
            </Text>
          </View>
        </View>
      </View>
    </DividedRow>
  );
}

/** 교환 신청 카드. 발송되면 바코드 기프티콘으로 바뀐다 */
function DeliveryCard({ delivery: d }: { delivery: Delivery }) {
  const nav = useNavigator();
  const review = d.status === 'needsReview';
  return (
    <View style={{ marginHorizontal: space.s20, marginVertical: space.s8, padding: space.s16, borderRadius: radius.tile, backgroundColor: review ? colors.wrongTint : colors.primaryTint }} testID={`delivery-${d.status}`}>
      <View style={{ flexDirection: 'row', alignItems: 'center' }}>
        <EmojiTile name={d.product.emoji} color={d.product.tile} tileSize={deliveryTileSize} emojiSize={deliveryEmojiSize} tileRadius={radius.tileSm} />
        <View style={{ flex: 1, marginLeft: space.s12 }}>
          <TitleSub title={review ? '확인이 더 필요해요' : d.status === 'sent' ? '보내 드렸어요' : '발송 준비 중'} sub={`${d.product.name} · ${d.requestedAt.getMonth() + 1}월 ${d.requestedAt.getDate()}일 교환`} titleWeight="heavy" titleColor={review ? 'wrongText' : 'primaryStrong'} />
        </View>
      </View>
      <Text size="label" color="sub" leading="normal" keepAll style={{ marginTop: space.s10 }}>
        {review ? '쓴 포인트는 돌려드렸어요. 고객센터에 문의해 주시면 빠르게 확인해 드릴게요.' : d.status === 'sent' ? '기프티콘이 안 보이면 고객센터에 문의해 주세요.' : `${d.deliverBy.getMonth() + 1}월 ${d.deliverBy.getDate()}일까지 보내 드려요. 오면 알림으로 알려 드릴게요.`}
      </Text>
      {review ? (
        <View style={{ marginTop: space.s10, flexDirection: 'row' }}>
          <SmallPrimaryButton label="고객센터 문의" onPress={() => nav.push(routes.support)} />
        </View>
      ) : null}
    </View>
  );
}
