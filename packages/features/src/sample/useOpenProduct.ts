import { routes, useNavigator } from '../app/navigation';
import { useSampleStore } from './store';

/** 교환 화면은 볼 상품을 예시 상태에 적고 연다 (주소는 앱마다 값을 넘기는 방법이 달라서) */
export function useOpenProduct() {
  const nav = useNavigator();
  const store = useSampleStore();
  return (productId: string) => {
    store.setState({ productId });
    nav.push(routes.exchange);
  };
}
