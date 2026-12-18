import { useMemo } from 'react';
import { useNavigation } from '@granite-js/react-native';
import type { AppRoute, Navigator } from '@dukbune/features';

/** Granite(React Navigation native-stack) 이동을 화면 이동 약속에 맞춘다. 화면 안에서만 부른다 */
export function useTossNavigator(): Navigator {
  const nav = useNavigation();
  return useMemo(
    () => ({
      push: (route: AppRoute) => nav.push(route),
      reset: (route: AppRoute) => nav.reset({ index: 0, routes: [{ name: route }] }),
      back: () => nav.goBack(),
      canGoBack: () => nav.canGoBack(),
    }),
    [nav],
  );
}
