import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Animated, Easing } from 'react-native';
import { Text, type TextProps } from './Text';
import { duration } from './tokens';
import { useReduceMotion } from './useReduceMotion';

/** 숫자가 올라가는 시간 */
const countUpMs = 700;
/** 통통 튀며 나타나는 시간 */
const popInMs = 520;
/** 아래에서 떠오르는 시간과 거리 */
const riseInMs = 420;
const riseInDistance = 16;
/** 한 번 튀는 시간 */
const bounceMs = 450;
/** 눈길 끌기 한 번 시간(커졌다 작아지기)과 횟수 */
const nudgeMs = 700;
const nudgeTimes = 3;
/** 떠오르며 사라지는 시간과 거리 */
const floatUpMs = 900;
const floatUpDistance = 44;
/** 바뀐 글자를 보여 주는 시간 */
const flashMs = 1600;

/** 0~1 진행을 곡선 f 로 바꾼다. 네이티브 드라이버에서도 돌도록 촘촘히 나눈 점으로 넘긴다 */
const steps = Array.from({ length: 41 }, (_, i) => i / 40);
const curve = (v: Animated.Value, f: (t: number) => number) => v.interpolate({ inputRange: steps, outputRange: steps.map(f) });

/** Flutter Curves.elasticOut */
const elasticOut = (t: number) => (t === 0 || t === 1 ? t : 2 ** (-10 * t) * Math.sin(((t - 0.1) * 2 * Math.PI) / 0.4) + 1);
const easeOutCubic = Easing.out(Easing.cubic);
const easeOut = Easing.bezier(0, 0, 0.58, 1);

/** 처음 나타날 때 한 번 0→1. 움직임 줄이기를 켜면 바로 끝난다 */
function useAppear(ms: number, delay: number) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    if (reduce) return v.setValue(1);
    const run = Animated.timing(v, { toValue: 1, duration: ms, delay, easing: Easing.linear, useNativeDriver: true });
    run.start();
    return () => run.stop();
  }, [reduce, v, ms, delay]);
  return v;
}

/** 처음 나타날 때 통통 튀며 커진다 (보상 결과, 도장) */
export function PopIn({ children, delay = 0 }: { children: ReactNode; delay?: number }) {
  const v = useAppear(popInMs, delay);
  const scale = curve(v, (t) => (t === 0 ? 0.6 : elasticOut(t) * 0.4 + 0.6 * t));
  return <Animated.View style={{ opacity: curve(v, easeOut), transform: [{ scale }] }}>{children}</Animated.View>;
}

/** 아래에서 살짝 올라오며 나타난다 */
export function RiseIn({ children, delay = 0 }: { children: ReactNode; delay?: number }) {
  const v = useAppear(riseInMs, delay);
  return <Animated.View style={{ opacity: curve(v, easeOutCubic), transform: [{ translateY: curve(v, (t) => riseInDistance * (1 - easeOutCubic(t))) }] }}>{children}</Animated.View>;
}

/** trigger 가 바뀔 때마다 한 번 통통 튄다 (먹이를 먹은 펫). 발밑을 기준으로 커진다 */
export function Bounce({ trigger, children }: { trigger: unknown; children: ReactNode }) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(1)).current;
  const first = useRef(true);
  useEffect(() => {
    if (first.current) {
      first.current = false;
      return;
    }
    if (reduce) return;
    v.setValue(0);
    const run = Animated.timing(v, { toValue: 1, duration: bounceMs, easing: Easing.linear, useNativeDriver: true });
    run.start();
    return () => run.stop();
  }, [trigger, reduce, v]);
  const scale = curve(v, (t) => 1 + 0.12 * Math.sin(Math.PI * t) * (1 - t * 0.5));
  return <Animated.View style={{ transformOrigin: 'bottom', transform: [{ scale }] }}>{children}</Animated.View>;
}

/** 몇 번만 살짝 커졌다 작아지며 눈길을 끈다 (배고플 때 먹이 주기 버튼). 계속 깜빡이지 않는다 */
export function Nudge({ children }: { children: ReactNode }) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(1)).current;
  useEffect(() => {
    if (reduce) return;
    const to = (toValue: number) => Animated.timing(v, { toValue, duration: nudgeMs / 2, easing: Easing.inOut(Easing.quad), useNativeDriver: true });
    const run = Animated.loop(Animated.sequence([to(1.06), to(1)]), { iterations: nudgeTimes });
    run.start();
    return () => run.stop();
  }, [reduce, v]);
  return <Animated.View style={{ transform: [{ scale: v }] }}>{children}</Animated.View>;
}

/** trigger 가 바뀔 때마다 위로 떠오르며 사라진다 (쓰다듬기 하트). 0 이면 보이지 않는다 */
export function FloatUp({ trigger, children }: { trigger: number; children: ReactNode }) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    if (trigger === 0) return;
    v.setValue(0);
    const run = Animated.timing(v, { toValue: 1, duration: floatUpMs, easing: Easing.linear, useNativeDriver: true });
    run.start();
    return () => run.stop();
  }, [trigger, v]);
  if (trigger === 0) return null;
  const transform = reduce ? [] : [{ translateY: curve(v, (t) => -floatUpDistance * easeOut(t)) }, { scale: curve(v, (t) => 0.7 + 0.3 * Math.min(1, t * 3)) }];
  return <Animated.View style={{ opacity: curve(v, (t) => 1 - t), transform }}>{children}</Animated.View>;
}

/** 글자가 바뀌면 새 글자가 커지며 들어온다. 처음에는 움직이지 않는다 */
export function SwitchText({ children, ...props }: Omit<TextProps, 'children'> & { children: string }) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(1)).current;
  const last = useRef(children);
  useEffect(() => {
    if (last.current === children) return;
    last.current = children;
    if (reduce) return;
    v.setValue(0);
    const run = Animated.timing(v, { toValue: 1, duration: duration.fast, easing: Easing.linear, useNativeDriver: true });
    run.start();
    return () => {
      run.stop();
      v.setValue(1);
    };
  }, [children, reduce, v]);
  return (
    <Animated.View style={{ transform: [{ scale: v }] }}>
      <Text {...props}>{children}</Text>
    </Animated.View>
  );
}

/** trigger 가 바뀌면 flash 를 잠깐 보여 주고 normal 로 돌아간다 (냠냠!) */
export function FlashText({ trigger, normal, flash, ...props }: Omit<TextProps, 'children'> & { trigger: unknown; normal: string; flash: string }) {
  const [on, setOn] = useState(false);
  const last = useRef(trigger);
  useEffect(() => {
    if (last.current === trigger) return;
    last.current = trigger;
    setOn(true);
    const t = setTimeout(() => setOn(false), flashMs);
    return () => clearTimeout(t);
  }, [trigger]);
  return <SwitchText {...props}>{on ? flash : normal}</SwitchText>;
}

/** 숫자가 이전 값에서 새 값으로 올라가며 바뀐다. begin 을 주면 처음 보일 때 그 값부터 올라간다 */
export function CountUp({ value, begin, children }: { value: number; begin?: number; children: (shown: number) => ReactNode }) {
  const reduce = useReduceMotion();
  const [shown, setShown] = useState(begin ?? value);
  const from = useRef(begin ?? value);
  useEffect(() => {
    if (reduce || from.current === value) {
      from.current = value;
      setShown(value);
      return;
    }
    const v = new Animated.Value(from.current);
    const id = v.addListener((e) => {
      from.current = Math.round(e.value);
      setShown(from.current);
    });
    Animated.timing(v, { toValue: value, duration: countUpMs, easing: easeOutCubic, useNativeDriver: false }).start(({ finished }) => {
      if (!finished) return;
      from.current = value;
      setShown(value);
    });
    return () => {
      v.removeListener(id);
      v.stopAnimation();
    };
  }, [reduce, value]);
  return <>{children(shown)}</>;
}
