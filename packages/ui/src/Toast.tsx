import { useEffect, useState, useSyncExternalStore } from 'react';
import { View } from 'react-native';
import { Text } from './Text';
import { colors, space } from './tokens';

/** Flutter 스낵바 기본 모양 */
const snackBarColor = '#323232';
const snackBarRadius = 4;

const toastMs = 2000;

let current: { message: string | null; id: number } = { message: null, id: 0 };
const listeners = new Set<() => void>();
const subscribe = (fn: () => void) => {
  listeners.add(fn);
  return () => void listeners.delete(fn);
};

/** 화면 아래 잠깐 뜨는 안내. ToastHost 가 있는 화면 어디서나 부른다 */
export function showToast(message: string) {
  current = { message, id: current.id + 1 };
  listeners.forEach((fn) => fn());
}

/** 아직 이어지지 않은 곳 */
export const showComingSoon = () => showToast('준비 중이에요');

/** 앱 맨 위에 하나만 둔다 */
export function ToastHost({ bottom = space.s16 }: { bottom?: number }) {
  const { message, id } = useSyncExternalStore(subscribe, () => current, () => current);
  const [shown, setShown] = useState(false);
  useEffect(() => {
    if (!id || !message) return;
    setShown(true);
    const t = setTimeout(() => setShown(false), toastMs);
    return () => clearTimeout(t);
  }, [id, message]);
  if (!shown || !message) return null;
  return (
    <View pointerEvents="none" style={{ position: 'absolute', left: space.s16, right: space.s16, bottom, zIndex: 100 }}>
      <View style={{ backgroundColor: snackBarColor, borderRadius: snackBarRadius, paddingHorizontal: space.s16, paddingVertical: space.s14, elevation: 6 }}>
        <Text size="label" keepAll announce="show" style={{ color: colors.onFill }}>
          {message}
        </Text>
      </View>
    </View>
  );
}
