import { createRoute } from '@granite-js/react-native';
import { RootScreen } from '@dukbune/features';

/** 처음 화면: 온보딩을 마쳤으면 홈, 아니면 약관 */
export const Route = createRoute('/', {
  component: RootScreen,
});
