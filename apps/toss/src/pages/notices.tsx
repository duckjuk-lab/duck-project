import { createRoute } from '@granite-js/react-native';
import { NoticesScreen } from '@dukbune/features';

export const Route = createRoute('/notices', {
  component: NoticesScreen,
});
