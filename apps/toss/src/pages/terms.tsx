import { createRoute } from '@granite-js/react-native';
import { TermsListScreen } from '@dukbune/features';

export const Route = createRoute('/terms', {
  component: TermsListScreen,
});
