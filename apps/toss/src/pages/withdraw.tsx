import { createRoute } from '@granite-js/react-native';
import { WithdrawScreen } from '@dukbune/features';

export const Route = createRoute('/withdraw', {
  component: WithdrawScreen,
});
