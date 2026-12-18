import { Empty } from '@/components/ui/card';

/** "전체"에서는 운영 도구를 쓸 수 없다: 어느 서비스의 데이터를 바꿀지 먼저 고른다 */
export function PickService() {
  return <Empty>위에서 서비스를 고르면 운영 도구가 보여요.</Empty>;
}
