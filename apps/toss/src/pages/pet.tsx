import { createRoute } from '@granite-js/react-native';
import { PetScreen } from '@dukbune/features';

export const Route = createRoute('/pet', {
  component: PetScreen,
});
