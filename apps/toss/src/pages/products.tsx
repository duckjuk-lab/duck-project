import { createRoute } from '@granite-js/react-native';
import { ProductsScreen } from '@dukbune/features';

export const Route = createRoute('/products', {
  component: ProductsScreen,
});
