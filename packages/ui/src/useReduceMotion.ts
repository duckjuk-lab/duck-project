import { useEffect, useState } from 'react';
import { AccessibilityInfo } from 'react-native';

/** 마지막으로 읽은 값. 새로 뜨는 부품이 설정을 다시 읽는 동안 잠깐 움직이지 않게 한다 */
let last = false;

/** 휴대폰의 '동작 줄이기' 설정 */
export function useReduceMotion(): boolean {
  const [on, setOn] = useState(last);
  useEffect(() => {
    let live = true;
    const update = (v: boolean) => {
      last = !!v;
      if (live) setOn(last);
    };
    void AccessibilityInfo.isReduceMotionEnabled?.()?.then(update);
    const sub = AccessibilityInfo.addEventListener('reduceMotionChanged', update);
    return () => {
      live = false;
      sub?.remove();
    };
  }, []);
  return on;
}
