import { useEffect, useRef, useState } from 'react';
import { Animated, Easing, View } from 'react-native';
import Svg, { Circle, G, Path, Text as SvgText } from 'react-native-svg';
import { adDailyLimit, rouletteAdSpinLimit, rouletteJackpot, rouletteSlots } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { CountUp, FlowScaffold, PopIn, PrimaryCta, Tap, Text, TextLink, announce, colors, fontSize, radius, showComingSoon, showToast, space, stroke } from '@dukbune/ui';
import { useApi } from '../app/api';
import { routes, useNavigator } from '../app/navigation';
import { snackAdPlacement, useAdUsed } from '../app/server';
import { useSample, useSampleActions, useSampleStore } from '../sample/store';

const pointerWidth = 22;
const pointerHeight = 20;

const wheelSize = 260;
/** 가운데에서 글자까지 (반지름 대비) */
const labelRadius = 0.68;
const spinTurns = 5;
const spinMs = 2800;
/** 결과를 보여 주고 전면 광고까지 기다리는 시간 */
const interstitialDelayMs = 1500;
const sweep = 360 / rouletteSlots.length;

/** 룰렛. 오늘의 미션(광고 10번)을 다 하면 무료 1번, 더 돌리려면 광고. Flutter: rewards/presentation/roulette_screen.dart */
export function RouletteScreen() {
  const nav = useNavigator();
  const api = useApi();
  const platform = usePlatform();
  const store = useSampleStore();
  const actions = useSampleActions();
  const watched = useAdUsed(snackAdPlacement);
  const freeUsed = useSample((s) => s.rouletteFreeUsed);
  const adSpins = useSample((s) => s.rouletteAdSpins);
  const lowered = useSample((s) => s.oddsLowered);
  const turn = useRef(new Animated.Value(0)).current;
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const [spinning, setSpinning] = useState(false);
  const [result, setResult] = useState<number | null>(null);
  useEffect(() => () => void (timer.current && clearTimeout(timer.current)), []);

  const hasFree = watched >= adDailyLimit && !freeUsed;
  const withAd = adSpins < rouletteAdSpinLimit;
  const label = spinning ? '돌아가는 중…' : hasFree ? '무료로 돌리기' : withAd ? '광고 보고 한 번 더 돌리기' : '오늘은 다 돌렸어요';

  const spin = async () => {
    const samples = api.samples;
    if (!samples) return showComingSoon();
    setSpinning(true);
    if (!hasFree) {
      const shown = await platform.ads.showRewarded('roulette_extra').catch(() => ({ rewarded: false }));
      if (!shown.rewarded) {
        setSpinning(false);
        return showToast('광고를 끝까지 봐야 돌릴 수 있어요');
      }
    }
    const points = actions.spin(hasFree);
    if (points === null) return setSpinning(false);
    // 당첨 값과 같은 칸 중 하나에 멈춘다
    const slots = rouletteSlots.flatMap((p, i) => (p === points ? [i] : []));
    const index = slots[Math.floor(Math.random() * slots.length)] ?? 0;
    setResult(null);
    turn.setValue(0);
    Animated.timing(turn, { toValue: spinTurns * 360 - (index * sweep + sweep / 2), duration: spinMs, easing: Easing.out(Easing.cubic), useNativeDriver: true }).start(() => {
      setSpinning(false);
      setResult(points);
      announce(`${points}포인트가 나왔어요`);
      void samples.post(points, 'roulette');
      timer.current = setTimeout(() => {
        if (store.getState().interstitialShown) return;
        store.setState({ interstitialShown: true });
        nav.push(routes.interstitial);
      }, interstitialDelayMs);
    });
  };

  return (
    <FlowScaffold
      leading="close"
      onLeading={nav.back}
      bottom={
        <View>
          <PrimaryCta label={label} testID="roulette-spin" onPress={(hasFree || withAd) && !spinning ? () => void spin() : null} />
          <View style={{ height: space.s4 }} />
          <TextLink label="당첨 확률 보기" onPress={() => nav.push(routes.odds)} />
        </View>
      }
    >
      <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, alignItems: 'center' }}>
        <Text size="headline2" weight="heavy" accessibilityRole="header">
          오늘의 룰렛
        </Text>
        <Text color="sub" align="center" keepAll style={{ marginTop: space.s6 }}>{`오늘의 미션을 다 하면 한 번 무료, 가끔 ${rouletteJackpot}P가 나와요`}</Text>
        {lowered ? (
          <Tap onPress={() => nav.push(routes.odds)} accessibilityLabel="오늘은 확률이 바뀌었어요. 바뀐 확률 보기" style={{ marginTop: space.s12, borderRadius: radius.buttonSm, backgroundColor: colors.primaryTint, paddingHorizontal: space.s14, paddingVertical: space.s8 }}>
            <Text size="label" weight="heavy" color="primaryStrong">
              오늘은 확률이 바뀌었어요 · 바뀐 확률 보기
            </Text>
          </Tap>
        ) : null}
        <View accessible accessibilityRole="image" accessibilityLabel="룰렛" style={{ width: wheelSize, height: wheelSize, marginTop: lowered ? space.s16 : space.s28, marginBottom: space.s24 }}>
          <Animated.View style={{ transform: [{ rotate: turn.interpolate({ inputRange: [0, 360], outputRange: ['0deg', '360deg'] }) }] }}>
            <Wheel />
          </Animated.View>
          <View style={{ position: 'absolute', top: 0, left: wheelSize / 2 - pointerWidth / 2 }}>
            <Svg width={pointerWidth} height={pointerHeight}>
              <Path d="M0 0H22L11 20Z" fill={colors.ink} />
            </Svg>
          </View>
        </View>
        {result !== null ? (
          <PopIn>
            <CountUp value={result} begin={0}>
              {(n) => (
                <Text size="display2" weight="heavy" color={result === rouletteJackpot ? 'primaryStrong' : 'ink'} testID="roulette-result">
                  {`+${n}P`}
                </Text>
              )}
            </CountUp>
          </PopIn>
        ) : null}
      </View>
    </FlowScaffold>
  );
}

/** 칸 색: 파스텔을 돌려 쓰고 큰 당첨 칸만 브랜드 연한 색 */
const slotColors = [colors.tileYellow, colors.tileSky, colors.tileMint, colors.tileLilac];
const r = wheelSize / 2;
const at = (deg: number) => `${r + r * Math.sin((deg * Math.PI) / 180)} ${r - r * Math.cos((deg * Math.PI) / 180)}`;

function Wheel() {
  return (
    <Svg width={wheelSize} height={wheelSize}>
      {rouletteSlots.map((p, i) => (
        <Path key={`slot-${i}`} d={`M${r} ${r}L${at(i * sweep)}A${r} ${r} 0 0 1 ${at((i + 1) * sweep)}Z`} fill={p === rouletteJackpot ? colors.primarySoft : slotColors[i % slotColors.length]} stroke={colors.surface} strokeWidth={stroke.selected} />
      ))}
      {rouletteSlots.map((p, i) => (
        <G key={`label-${i}`} transform={`rotate(${(i + 0.5) * sweep} ${r} ${r})`}>
          <SvgText x={r} y={r - r * labelRadius + fontSize.title4 * 0.35} textAnchor="middle" fontSize={fontSize.title4} fontWeight="800" fill={p === rouletteJackpot ? colors.primaryStrong : colors.ink}>
            {`${p}P`}
          </SvgText>
        </G>
      ))}
      <Circle cx={r} cy={r} r={r - 1} fill="none" stroke={colors.border} strokeWidth={stroke.selected} />
    </Svg>
  );
}
