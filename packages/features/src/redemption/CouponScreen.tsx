import { useState } from 'react';
import { View } from 'react-native';
import Svg, { Rect } from 'react-native-svg';
import { ConfirmSheet, EmojiTile, FlowScaffold, PrimaryCta, Text, colors, radius, space, stroke } from '@dukbune/ui';
import { useNavigator } from '../app/navigation';
import { useAskReview } from '../rewards/RewardParts';
import { useSample, useSampleActions } from '../sample/store';

const missingTop = 120;
const couponTileSize = 180;
const couponEmojiSize = 112;
const codeSpacing = 3;

/** 교환한 기프티콘 바코드. Flutter: redemption/presentation/coupon_screen.dart */
export function CouponScreen() {
  const nav = useNavigator();
  const review = useAskReview();
  const { markUsed } = useSampleActions();
  const id = useSample((s) => s.couponId);
  const coupon = useSample((s) => s.coupons.find((c) => c.id === (id ?? s.coupons[0]?.id)));
  const [asking, setAsking] = useState(false);
  if (!coupon) {
    return (
      <FlowScaffold title="기프티콘" onLeading={nav.back}>
        <Text size="bodyLarge" color="sub" align="center" style={{ paddingTop: missingTop }}>
          기프티콘을 찾을 수 없어요
        </Text>
      </FlowScaffold>
    );
  }
  const { product: p, validUntil: until, used } = coupon;
  return (
    <FlowScaffold title="기프티콘" onLeading={nav.back} bottom={<PrimaryCta label={used ? '사용 완료된 기프티콘이에요' : '사용 완료로 표시하기'} testID="coupon-use" onPress={used ? null : () => setAsking(true)} />}>
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s20, alignItems: 'center' }}>
        <View style={{ opacity: used ? 0.4 : 1 }}>
          <EmojiTile name={p.emoji} color={p.tile} tileSize={couponTileSize} emojiSize={couponEmojiSize} tileRadius={radius.art} />
        </View>
        <Text color="sub" style={{ marginTop: space.s18 }}>
          {p.brand}
        </Text>
        <Text size="title1" weight="heavy" align="center" keepAll accessibilityRole="header" style={{ marginTop: space.s4 }}>
          {p.name}
        </Text>
        <View style={{ alignSelf: 'stretch', alignItems: 'center', marginTop: space.s22, paddingHorizontal: space.s16, paddingVertical: space.s20, borderRadius: radius.card, borderWidth: stroke.line, borderColor: colors.borderSoft }}>
          <View accessible accessibilityRole="image" accessibilityLabel="바코드" style={{ opacity: used ? 0.25 : 1 }}>
            <Barcode code={coupon.barcode} />
          </View>
          <Text size="subtitle" weight="bold" style={{ marginTop: space.s10, letterSpacing: codeSpacing }}>
            {coupon.barcode}
          </Text>
        </View>
        <View style={{ alignSelf: 'stretch', flexDirection: 'row', marginTop: space.s14, paddingHorizontal: space.s16, paddingVertical: space.s14, borderRadius: radius.button, backgroundColor: colors.bg }}>
          <Text color="sub" style={{ flex: 1 }}>
            {used ? '상태' : '쓸 수 있는 기간'}
          </Text>
          <Text weight="bold">{used ? '사용 완료' : `${until.getFullYear()}년 ${until.getMonth() + 1}월 ${until.getDate()}일까지`}</Text>
        </View>
        <Text size="label" color="sub" leading="normal" align="center" keepAll style={{ marginTop: space.s14 }}>
          매장에서 바코드를 보여주세요. 다 쓰면 기프티콘함에서 사용 완료로 바뀌어요.
        </Text>
      </View>
      <ConfirmSheet
        visible={asking}
        onClose={() => setAsking(false)}
        title="사용 완료로 표시할까요?"
        message="매장에서 쓰고 난 뒤에 눌러 주세요. 기프티콘함의 사용 완료 목록으로 옮겨져요."
        confirmLabel="사용 완료로 표시"
        onConfirm={() => {
          markUsed(coupon.id);
          review.ask(nav.back);
        }}
      />
      {review.sheet}
    </FlowScaffold>
  );
}

const barcode = { width: 220, height: 72, bars: 48 };

/** 바코드 모양 (스캔용이 아닌 표시용). 발급 연동 때 공급사 바코드로 바꾼다 */
function Barcode({ code }: { code: string }) {
  const digits = code.replace(/\D/g, '');
  const widths = Array.from({ length: barcode.bars }, (_, i) => 1 + ((digits ? digits.charCodeAt(i % digits.length) + i * 7 : i) % 4));
  const scale = barcode.width / widths.reduce((a, b) => a + b, 0);
  let x = 0;
  const bars = widths.map((w, i) => {
    const bar = i % 2 === 0 ? <Rect key={i} x={x} y={0} width={w * scale} height={barcode.height} fill={colors.ink} /> : null;
    x += w * scale;
    return bar;
  });
  return (
    <Svg width={barcode.width} height={barcode.height}>
      {bars}
    </Svg>
  );
}
