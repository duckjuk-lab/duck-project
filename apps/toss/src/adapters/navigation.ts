import { useMemo } from 'react';
import { useNavigation } from '@granite-js/react-native';
import { routes, type AppRoute, type Navigator } from '@dukbune/features';

/** 토스에는 로그인 화면이 없다 (토스 로그인은 앱을 열 때 한다). 로그아웃하면 처음 화면으로 보낸다 */
const screenOf = (route: AppRoute) => (route === routes.login ? routes.root : route);

/** Granite(React Navigation native-stack) 이동을 화면 이동 약속에 맞춘다. 화면 안에서만 부른다 */
export function useTossNavigator(): Navigator {
  const nav = useNavigation();
  return useMemo(() => {
    // 주소가 25개를 넘으면 TypeScript 가 오버로드를 못 좁힌다
    const push = nav.push as (screen: AppRoute) => void;
    return {
      push: (route: AppRoute) => push(screenOf(route)),
      reset: (route: AppRoute) => nav.reset({ index: 0, routes: [{ name: screenOf(route) }] }),
      back: () => nav.goBack(),
      canGoBack: () => nav.canGoBack(),
    };
  }, [nav]);
}
