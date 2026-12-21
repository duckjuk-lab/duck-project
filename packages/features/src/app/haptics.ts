import { useEffect } from 'react';
import { usePlatform } from '@dukbune/platform';

/** 보상·먹이 주기처럼 손에 느낌이 필요한 순간. Flutter: feedback.dart rewardHaptic */
export function useRewardHaptic(): () => void {
  const { haptics } = usePlatform();
  return () => haptics.light();
}

/** 화면이 처음 보일 때 진동 한 번 (보상 결과 화면). Flutter: feedback.dart HapticOnShow */
export function useHapticOnShow() {
  const { haptics } = usePlatform();
  useEffect(() => haptics.light(), [haptics]);
}
