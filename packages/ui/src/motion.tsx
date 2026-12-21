import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Animated, Easing } from 'react-native';
import { useReduceMotion } from './useReduceMotion';

/** 0에서 톡 튀어나오는 그림 (보상). 움직임 줄이기를 켜면 바로 보인다 */
export function PopIn({ children, delay = 0 }: { children: ReactNode; delay?: number }) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(0)).current;
  useEffect(() => {
    if (reduce) v.setValue(1);
    else Animated.timing(v, { toValue: 1, duration: 700, delay, easing: Easing.elastic(1.2), useNativeDriver: true }).start();
  }, [reduce, v, delay]);
  return <Animated.View style={{ transform: [{ scale: v }] }}>{children}</Animated.View>;
}

/** trigger 가 바뀔 때마다 한 번 통 튄다 (먹이를 먹었을 때) */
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
    v.setValue(0.86);
    Animated.spring(v, { toValue: 1, friction: 3, tension: 140, useNativeDriver: true }).start();
  }, [trigger, reduce, v]);
  return <Animated.View style={{ transform: [{ scale: v }] }}>{children}</Animated.View>;
}

/** 누를 곳을 세 번 커졌다 작아지며 알린다 */
export function Nudge({ children }: { children: ReactNode }) {
  const reduce = useReduceMotion();
  const v = useRef(new Animated.Value(1)).current;
  useEffect(() => {
    if (reduce) return;
    const to = (toValue: number) => Animated.timing(v, { toValue, duration: 350, easing: Easing.inOut(Easing.quad), useNativeDriver: true });
    const run = Animated.loop(Animated.sequence([to(1.06), to(1)]), { iterations: 3 });
    run.start();
    return () => run.stop();
  }, [reduce, v]);
  return <Animated.View style={{ transform: [{ scale: v }] }}>{children}</Animated.View>;
}

const flashMs = 1600;

/** trigger 가 바뀌면 잠깐 flash 를 보였다가 normal 로 돌아온다 (냠냠!) */
export function useFlash(trigger: unknown, normal: string, flash: string): string {
  const [on, setOn] = useState(false);
  const last = useRef(trigger);
  useEffect(() => {
    if (last.current === trigger) return;
    last.current = trigger;
    setOn(true);
    const t = setTimeout(() => setOn(false), flashMs);
    return () => clearTimeout(t);
  }, [trigger]);
  return on ? flash : normal;
}

/** 0부터 올라가는 숫자. 그리는 쪽에서 글자로 만든다 */
export function CountUp({ value, children }: { value: number; children: (shown: number) => ReactNode }) {
  const reduce = useReduceMotion();
  const [shown, setShown] = useState(reduce ? value : 0);
  useEffect(() => {
    if (reduce) {
      setShown(value);
      return;
    }
    const v = new Animated.Value(0);
    const id = v.addListener((e) => setShown(Math.round(e.value)));
    Animated.timing(v, { toValue: value, duration: 700, easing: Easing.out(Easing.cubic), useNativeDriver: false }).start(() => setShown(value));
    return () => {
      v.removeListener(id);
      v.stopAnimation();
    };
  }, [reduce, value]);
  return <>{children(shown)}</>;
}
