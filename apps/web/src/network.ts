import { ApiError, type Api } from '@dukbune/api';

/**
 * 느리거나 끊긴 네트워크 흉내. 주소의 # 앞에 붙인다.
 * - ?net=slow   모든 요청이 7초 걸린다
 * - ?net=off    모든 요청이 실패한다
 * - ?net=send   읽기는 되고 보내기(출석·먹이·퀴즈·문의 등)만 실패한다
 * 부를 때마다 주소를 다시 읽으므로, 콘솔에서 history.replaceState 로 값을 지우면 연결이 돌아온 것처럼 된다.
 */
const slowMs = 7000;
const reads = new Set(['status', 'snapshot', 'myEarnedPoints', 'current', 'affection', 'today', 'rouletteOdds', 'recentRouletteWins', 'placements', 'usedToday', 'forChannel', 'productIdByAppId', 'history', 'list', 'hasRequired']);

export function withNetwork(api: Api): Api {
  const wrap = (name: string, fn: (...args: unknown[]) => Promise<unknown>) => async (...args: unknown[]) => {
    const net = new URLSearchParams(window.location.search).get('net');
    if (net === 'slow') await new Promise((r) => setTimeout(r, slowMs));
    if (net === 'off' || (net === 'send' && !reads.has(name))) throw new ApiError('network (preview)');
    return fn(...args);
  };
  return Object.fromEntries(
    Object.entries(api).map(([group, methods]) => [group, Object.fromEntries(Object.entries(methods).map(([name, fn]) => [name, wrap(name, fn as never)]))]),
  ) as unknown as Api;
}
