import { createRoute } from '@granite-js/react-native';
import { NotificationSettingsScreen } from '@dukbune/features';

export const Route = createRoute('/notification-settings', {
  component: NotificationSettingsScreen,
});
