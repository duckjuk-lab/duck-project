import { createRoute } from '@granite-js/react-native';
import { PointsScreen } from '@dukbune/features';

export const Route = createRoute('/points', {
  component: PointsScreen,
});
