import { useState } from 'react';
import { View } from 'react-native';
import { formatPoint } from '@dukbune/core';
import { Badge, ChipTabs, DividedRow, EmojiTile, EmptyState, FlowScaffold, Icon, Sheet, Tap, Text, colors, radius, showToast, size, space, stroke, type ColorName } from '@dukbune/ui';
import { useClock } from '../app/api';
import { useNavigator } from '../app/navigation';
import { canInquire, collectablePoints, offerKinds, offerSorts, offerStatuses, visibleOffers, type Offer, type OfferKind, type OfferSort, type OfferStatus, type Participation } from '../sample/offers';
import { useSample, useSampleActions } from '../sample/store';
import { OfferDetailSheet, OfferInquirySheet, OfferRow } from './OfferSheets';

const joinedTileSize = 48;
const joinedEmojiSize = 28;
const pendingBadgeHeight = 32;

const kindChips = [{ id: 'all', label: '전체' }, ...(Object.keys(offerKinds) as OfferKind[]).map((id) => ({ id, label: offerKinds[id] }))] as const;
const sorts = Object.keys(offerSorts) as OfferSort[];

/** 포인트 충전소: 미션 목록(종류·정렬) + 내 참여 내역. Flutter: benefit/presentation/point_station_screen.dart */
export function PointStationScreen() {
  const nav = useNavigator();
  const all = useSample((s) => s.offers);
  const joined = useSample((s) => s.participations);
  const [tab, setTab] = useState<'offers' | 'mine'>('offers');
  const pending = joined.filter((p) => p.status === 'pending').length;
  return (
    <FlowScaffold title="포인트 충전소" onLeading={nav.back}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s4, paddingBottom: space.s20 }}>
        <View style={{ padding: space.cardPad, borderRadius: radius.card, backgroundColor: colors.inverse }}>
          <Text size="label" color="onInverseSub">
            지금 모을 수 있는 포인트
          </Text>
          <Text size="display2" weight="heavy" color="onPrimary" leading="display" style={{ marginTop: space.s2 }}>{formatPoint(collectablePoints(all, joined))}</Text>
          {pending > 0 ? (
            <Tap onPress={() => setTab('mine')} accessibilityLabel={`확인 중인 미션 ${pending}건 보기`} style={{ marginTop: space.s12, alignSelf: 'flex-start', minHeight: size.iconButton, justifyContent: 'center' }}>
              <View style={{ minHeight: pendingBadgeHeight, paddingHorizontal: space.s12, borderRadius: radius.pill, backgroundColor: colors.inverseRaised, justifyContent: 'center' }}>
                <Text size="caption" weight="bold" color="onPrimary">{`확인 중인 미션 ${pending}건 보기`}</Text>
              </View>
            </Tap>
          ) : null}
        </View>
      </View>
      <View accessibilityRole="tablist" style={{ flexDirection: 'row', paddingHorizontal: space.s20, marginBottom: space.s16 }}>
        <UnderlineTab label="미션" on={tab === 'offers'} onPress={() => setTab('offers')} />
        <UnderlineTab label={joined.length > 0 ? `내 참여 ${joined.length}` : '내 참여'} on={tab === 'mine'} onPress={() => setTab('mine')} />
      </View>
      {tab === 'offers' ? <OfferList /> : <MyParticipations />}
    </FlowScaffold>
  );
}

function UnderlineTab({ label, on, onPress }: { label: string; on: boolean; onPress: () => void }) {
  return (
    <Tap onPress={onPress} selected={on} accessibilityRole="tab" accessibilityLabel={label} style={{ flex: 1, minHeight: size.buttonMd, alignItems: 'center', justifyContent: 'center', borderBottomWidth: on ? stroke.selected : stroke.line, borderBottomColor: on ? colors.ink : colors.line }}>
      <Text size="bodyLarge" weight={on ? 'heavy' : 'medium'} color={on ? 'ink' : 'sub'}>
        {label}
      </Text>
    </Tap>
  );
}

function OfferList() {
  const all = useSample((s) => s.offers);
  const joined = useSample((s) => s.participations);
  const [kind, setKind] = useState<(typeof kindChips)[number]['id']>('all');
  const [sort, setSort] = useState<OfferSort>('points');
  const [sorting, setSorting] = useState(false);
  const [open, setOpen] = useState<Offer | null>(null);
  const offers = visibleOffers(all, joined, { kind: kind === 'all' ? undefined : kind, sort });
  if (all.length === 0) return <EmptyState emoji="baby-chick" title="충전소를 준비하고 있어요" message="열리면 여기에 미션이 보여요" />;
  return (
    <View>
      <ChipTabs items={kindChips} value={kind} onChange={setKind} />
      <View style={{ flexDirection: 'row', alignItems: 'center', paddingLeft: space.s20, paddingRight: space.s8, paddingTop: space.s8 }}>
        <Text size="label" color="sub" style={{ flex: 1 }}>{`미션 ${offers.length}개`}</Text>
        <Tap onPress={() => setSorting(true)} accessibilityLabel={`정렬: ${offerSorts[sort]}`} style={{ minHeight: size.iconButton, paddingHorizontal: space.s12, flexDirection: 'row', alignItems: 'center' }}>
          <Text size="label" weight="bold" style={{ marginRight: space.s2 }}>
            {offerSorts[sort]}
          </Text>
          <Icon name="chevronRight" size="xs" />
        </Tap>
      </View>
      {offers.length === 0 ? (
        <EmptyState emoji="baby-chick" title="지금 참여할 미션이 없어요" message="새 미션은 매일 들어와요" />
      ) : (
        <View style={{ paddingHorizontal: space.s20 }}>
          {offers.map((o, i) => (
            <OfferRow key={o.id} offer={o} onPress={() => setOpen(o)} showDivider={i < offers.length - 1} />
          ))}
        </View>
      )}
      <Text size="caption" color="sub" leading="normal" keepAll style={{ paddingHorizontal: space.s20, paddingTop: space.s20, paddingBottom: space.s32 }}>
        미션 확인은 광고 제휴사가 해요. 포인트가 안 들어오면 내 참여에서 확인을 요청할 수 있어요.
      </Text>
      <Sheet visible={sorting} onClose={() => setSorting(false)}>
        <Text size="title3" weight="heavy" accessibilityRole="header" style={{ marginBottom: space.s8 }}>
          정렬
        </Text>
        {sorts.map((s, i) => (
          <DividedRow
            key={s}
            accessibilityLabel={`${offerSorts[s]}${s === sort ? ', 선택됨' : ''}`}
            showDivider={i < sorts.length - 1}
            onPress={() => {
              setSort(s);
              setSorting(false);
            }}
          >
            <View style={{ flexDirection: 'row', alignItems: 'center', minHeight: space.s24 }}>
              <Text size="bodyLarge" weight={s === sort ? 'heavy' : 'regular'} style={{ flex: 1 }}>
                {offerSorts[s]}
              </Text>
              {s === sort ? <Icon name="check" color="primaryStrong" /> : null}
            </View>
          </DividedRow>
        ))}
      </Sheet>
      <OfferDetailSheet offer={open} onClose={() => setOpen(null)} />
    </View>
  );
}

const statusTone: Record<OfferStatus, [ColorName, ColorName]> = { pending: ['primarySoft', 'primaryStrong'], granted: ['rightTint', 'rightText'], rejected: ['wrongTint', 'wrongText'] };
const two = (n: number) => String(n).padStart(2, '0');

/** 내 참여: 확인 중 / 받음 / 지급 안 됨, 미지급 확인 요청 */
function MyParticipations() {
  const now = useClock()();
  const joined = useSample((s) => s.participations);
  const actions = useSampleActions();
  const [asking, setAsking] = useState<Participation | null>(null);
  if (joined.length === 0) return <EmptyState emoji="baby-chick" title="아직 참여한 미션이 없어요" message="미션에 참여하면 여기서 진행 상황을 볼 수 있어요" />;
  return (
    <View style={{ paddingHorizontal: space.s20, paddingBottom: space.s32 }}>
      {joined.map((p, i) => {
        const [background, color] = statusTone[p.status];
        const granted = p.status === 'granted';
        return (
          <DividedRow key={p.offer.id} showDivider={i < joined.length - 1}>
            <View style={{ flexDirection: 'row', alignItems: 'center' }}>
              <EmojiTile name={p.offer.emoji} color={p.offer.tile} tileSize={joinedTileSize} emojiSize={joinedEmojiSize} />
              <View style={{ flex: 1, marginLeft: space.s14 }}>
                <Text size="bodyLarge" weight="semibold" keepAll>
                  {p.offer.title}
                </Text>
                <Text size="caption" color="sub" style={{ marginTop: space.s2, marginBottom: space.s6 }}>{`${p.at.getMonth() + 1}월 ${p.at.getDate()}일 ${two(p.at.getHours())}:${two(p.at.getMinutes())}`}</Text>
                <View style={{ flexDirection: 'row', flexWrap: 'wrap', gap: space.s6 }}>
                  <Badge label={offerStatuses[p.status]} background={background} color={color} />
                  {p.inquired ? <Badge label="확인 요청 중" /> : null}
                </View>
                {canInquire(p, now) ? (
                  <Tap onPress={() => setAsking(p)} accessibilityLabel={`${p.offer.title}, 포인트가 안 들어왔어요`} style={{ minHeight: size.buttonSm, alignSelf: 'flex-start', justifyContent: 'center' }}>
                    <Text size="label" weight="bold" color="sub" style={{ textDecorationLine: 'underline' }}>
                      포인트가 안 들어왔어요
                    </Text>
                  </Tap>
                ) : null}
              </View>
              <Text size="bodyLarge" weight="heavy" color={granted ? 'primaryStrong' : 'placeholder'} style={{ marginLeft: space.s8 }}>{`${granted ? '+' : ''}${formatPoint(p.offer.points)}`}</Text>
            </View>
          </DividedRow>
        );
      })}
      <OfferInquirySheet
        target={asking}
        onClose={() => setAsking(null)}
        onSent={(p) => {
          actions.inquireOffer(p.offer.id);
          showToast('확인을 요청했어요. 결과는 알림으로 알려 드려요');
        }}
      />
    </View>
  );
}
