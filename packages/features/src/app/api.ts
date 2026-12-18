import { createContext, useContext } from 'react';
import type { Api } from '@dukbune/api';

const ApiContext = createContext<Api | null>(null);
export const ApiProvider = ApiContext.Provider;

/** 서버 호출 모음. 개발 중에는 createMockApi, 로그인이 붙으면 createApi */
export function useApi(): Api {
  const api = useContext(ApiContext);
  if (!api) throw new Error('useApi: AppProviders 안에서 써야 해요');
  return api;
}

const ClockContext = createContext<() => Date>(() => new Date());
export const ClockProvider = ClockContext.Provider;

/** 지금 시각. 테스트에서는 고정한다 */
export function useClock(): () => Date {
  return useContext(ClockContext);
}
