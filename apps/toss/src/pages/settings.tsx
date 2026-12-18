import { createRoute } from '@granite-js/react-native';
import { SettingsScreen } from '@dukbune/features';

export const Route = createRoute('/settings', {
  component: SettingsScreen,
});
