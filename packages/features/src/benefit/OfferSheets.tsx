import { useEffect, useState } from 'react';
import { View } from 'react-native';
import { formatPoint } from '@dukbune/core';
import { Badge, ConfirmSheet, DividedRow, EmojiTile, MascotBubble, PrimaryCta, Sheet, SubtleButton, Text, colors, radius, showComingSoon, showToast, size, space } from '@dukbune/ui';
import { useApi, useClock } from '../app/api';
import { offerKinds, offerStatuses, participationOf, type Offer, type Participation } from '../sample/offers';
import { useSample, useSampleActions } from '../sample/store';

const rowTileSize = 64;
const rowEmojiSize = 40;
const detailEmojiSize = 44;
const stepNumberSize = 22;
const factLabelWidth = 84;

/** 포인트 충전소 한 줄 (혜택 탭·충전소 화면). Flutter: benefit/presentation/offer_row.dart */
export function OfferRow({ offer, onPress, showDivider = true }: { offer: Offer; onPress: () => void; showDivider?: boolean }) {
  const status = useSample((s) => participationOf(s.participations, offer.id)?.status);
  const points = `+${formatPoint(offer.points)}`;
  return (
    <DividedRow onPress={onPress} showDivider={showDivider} accessibilityLabel={`광고, ${offer.title}, ${offer.hint}, ${points}${status ? `, ${offerStatuses[status]}` : `, 약 ${offer.minutesLabel}`}`}>
      <View style={{ flexDirection: 'row', alignItems: 'center' }}>
        <EmojiTile name={offer.emoji} color={offer.tile} tileSize={rowTileSize} emojiSize={rowEmojiSize} tileRadius={radius.tile} />
        <View style={{ flex: 1, marginLeft: space.s16 }}>
          {/* 광고주 미션이라 광고임을 밝힌다 */}
          <Text size="label" color="sub">{`광고 · ${offer.hint}`}</Text>
          <Text size="subtitle" weight="semibold" style={{ marginTop: space.s2 }}>
            {offer.title}
          </Text>
          <View style={{ marginTop: space.s4, flexDirection: 'row', flexWrap: 'wrap', alignItems: 'center', columnGap: space.s6, rowGap: space.s4 }}>
            <Text size="title4" weight="heavy" color={status ? 'sub' : 'primaryStrong'}>
              {points}
            </Text>
            {status ? (
              <View style={{ alignSelf: 'center' }}>
                <Badge label={offerStatuses[status]} background="primarySoft" color="primaryStrong" />
              </View>
            ) : (
              <>
                <View style={{ alignSelf: 'center' }}>
                  <Badge label={offer.minutesLabel} />
                </View>
                {offer.isNew ? (
                  <View style={{ alignSelf: 'center' }}>
                    <Badge label="NEW" background="rightTint" color="rightText" />
                  </View>
                ) : null}
              </>
            )}
          </View>
        </View>
      </View>
    </DividedRow>
  );
}

const consentLines = ['미션 확인을 위해 회원 번호와 광고 ID를 광고 제휴사에 보내요', '포인트는 광고주가 확인한 뒤에 들어와요', '조건을 지키지 않으면 포인트가 지급되지 않아요'];

/** 미션 상세 시트. 첫 참여면 같은 시트에서 제3자 제공 동의를 먼저 받는다. Flutter: offer_sheets.dart */
export function OfferDetailSheet({ offer, onClose }: { offer: Offer | null; onClose: () => void }) {
  const clock = useClock();
  const { samples } = useApi();
  const actions = useSampleActions();
  const consented = useSample((s) => s.offerConsented);
  const participations = useSample((s) => s.participations);
  const [asking, setAsking] = useState(false);
  // 닫히는 동안에도 내용이 남아 있게 마지막 미션을 기억한다
  const [last, setLast] = useState(offer);
  useEffect(() => {
    if (offer) setLast(offer);
    setAsking(false);
  }, [offer]);
  const shown = offer ?? last;
  if (!shown) return null;
  const joined = participationOf(participations, shown.id);

  const join = () => {
    onClose();
    // 오퍼월사 계약 전: 진짜 서버에 붙은 앱에서는 참여를 만들지 않는다
    if (!samples) return showComingSoon();
    actions.joinOffer(shown, clock());
    showToast('미션을 마치면 포인트가 들어와요. 내 참여에서 볼 수 있어요');
  };

  return (
    <Sheet visible={!!offer} onClose={onClose}>
      {asking ? <Consent onAgree={join} onLater={() => setAsking(false)} /> : <Detail offer={shown} joined={joined} onJoin={() => (consented ? join() : setAsking(true))} />}
    </Sheet>
  );
}

function Detail({ offer, joined, onJoin }: { offer: Offer; joined?: Participation; onJoin: () => void }) {
  const points = formatPoint(offer.points);
  return (
    <View>
      <View style={{ flexDirection: 'row', alignItems: 'center' }}>
        <EmojiTile name={offer.emoji} color={offer.tile} tileSize={size.listThumb} emojiSize={detailEmojiSize} tileRadius={radius.tile} />
        <View style={{ flex: 1, marginLeft: space.s16 }}>
          <Text size="label" color="sub">{`광고 · ${offerKinds[offer.kind]}`}</Text>
          <Text size="title3" weight="heavy" leading="tight" keepAll accessibilityRole="header" style={{ marginTop: space.s2 }}>
            {offer.title}
          </Text>
        </View>
      </View>
      <View style={{ marginTop: space.s20, padding: space.s16, borderRadius: radius.cardSm, backgroundColor: colors.primaryTint }}>
        <Text size="label" color="sub">
          받는 포인트
        </Text>
        <Text size="display2" weight="heavy" color="primaryStrong" leading="display">{`+${points}`}</Text>
        <View style={{ height: space.s8 }} />
        <InfoLine label="걸리는 시간" value={`약 ${offer.minutesLabel}`} />
        <View style={{ height: space.s2 }} />
        <InfoLine label="포인트 지급" value={offer.payout} />
      </View>
      <Text size="subtitle" weight="heavy" accessibilityRole="header" style={{ marginTop: space.s24, marginBottom: space.s12 }}>
        이렇게 하면 돼요
      </Text>
      {offer.steps.map((step, i) => (
        <View key={step} style={{ flexDirection: 'row', marginBottom: space.s10 }}>
          <View style={{ width: stepNumberSize, height: stepNumberSize, borderRadius: radius.pill, backgroundColor: colors.ink, alignItems: 'center', justifyContent: 'center' }}>
            <Text size="caption2" weight="heavy" color="onFill" compact>
              {i + 1}
            </Text>
          </View>
          <Text leading="normal" keepAll style={{ flex: 1, marginLeft: space.s10 }}>
            {step}
          </Text>
        </View>
      ))}
      {offer.cautions.length > 0 ? (
        <View style={{ marginTop: space.s10, padding: space.s14, borderRadius: radius.tileSm, backgroundColor: colors.bg }}>
          <Text size="label" weight="bold" style={{ marginBottom: space.s6 }}>
            꼭 확인해 주세요
          </Text>
          {offer.cautions.map((c) => (
            <Text key={c} size="caption" color="sub" leading="normal" keepAll>{`· ${c}`}</Text>
          ))}
        </View>
      ) : null}
      <View style={{ height: space.s20 }} />
      <PrimaryCta label={joined ? `이미 참여했어요 · ${offerStatuses[joined.status]}` : `참여하고 ${points} 받기`} onPress={joined ? null : onJoin} testID="offer-join" />
    </View>
  );
}

function InfoLine({ label, value }: { label: string; value: string }) {
  return (
    <View style={{ flexDirection: 'row' }}>
      <Text size="label" color="sub" style={{ width: factLabelWidth }}>
        {label}
      </Text>
      <Text size="label" weight="semibold" keepAll style={{ flex: 1 }}>
        {value}
      </Text>
    </View>
  );
}

/** 첫 참여 때 1회: 충전소 안내 + 광고 ID 제3자 제공 동의 */
function Consent({ onAgree, onLater }: { onAgree: () => void; onLater: () => void }) {
  return (
    <View>
      <View style={{ flexDirection: 'row' }}>
        <MascotBubble message="광고주 미션을 하면 포인트를 드려요" bubbleColor="bg" />
      </View>
      <Text size="title3" weight="heavy" accessibilityRole="header" style={{ marginTop: space.s20, marginBottom: space.s8 }}>
        포인트 충전소 이용 안내
      </Text>
      {consentLines.map((line) => (
        <Text key={line} color="sub" leading="normal" keepAll style={{ marginBottom: space.s4 }}>{`· ${line}`}</Text>
      ))}
      <View style={{ height: space.s20 }} />
      <PrimaryCta label="동의하고 참여하기" onPress={onAgree} testID="offer-agree" />
      <View style={{ height: space.s6 }} />
      <SubtleButton label="다음에 할게요" onPress={onLater} />
    </View>
  );
}

/** 포인트가 안 들어왔을 때 문의 */
export function OfferInquirySheet({ target, onClose, onSent }: { target: Participation | null; onClose: () => void; onSent: (p: Participation) => void }) {
  const [last, setLast] = useState(target);
  useEffect(() => {
    if (target) setLast(target);
  }, [target]);
  if (!last) return null;
  return (
    <ConfirmSheet
      visible={!!target}
      onClose={onClose}
      title="포인트가 안 들어왔나요?"
      message={`"${last.offer.title}" 참여 기록을 광고 제휴사에 보내 확인을 요청해요. 결과는 보통 3~5일 안에 알림으로 알려 드려요.`}
      confirmLabel="확인 요청하기"
      onConfirm={() => onSent(last)}
    />
  );
}
