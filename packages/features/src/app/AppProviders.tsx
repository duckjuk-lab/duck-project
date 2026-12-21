import { useState, type ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { Api } from '@dukbune/api';
import { usePlatform } from '@dukbune/platform';
import { HostNavigationProvider, ToastHost } from '@dukbune/ui';
import { ApiProvider, ClockProvider } from './api';
import { SampleProvider, type SampleState } from '../sample/store';
import { NavigatorProvider, type UseNavigator } from './navigation';

/** 탭바·아래 고정 버튼을 가리지 않는 높이 */
const toastBottom = 92;

/** 서버 데이터를 다시 읽는 간격. 보상을 받으면 바로 무효화하므로 길게 둔다 (요청 수 절약) */
const staleTime = 60_000;

export function createQueryClient() {
  return new QueryClient({
    defaultOptions: {
      // networkMode: 끊겼을 때 조용히 멈춰 있지 않고 실패로 알린다
      queries: { staleTime, retry: 1, networkMode: 'always' },
      // 지급 요청은 서버가 idempotency 로 지키지만, 화면이 몰래 다시 보내지 않게 한다
      mutations: { retry: 0, networkMode: 'always' },
    },
  });
}

export interface AppProvidersProps {
  api: Api;
  useNavigator: UseNavigator;
  clock?: () => Date;
  queryClient?: QueryClient;
  /** 서버가 없는 화면의 예시 상태 (화면 모음·테스트) */
  sample?: Partial<SampleState>;
  children: ReactNode;
}

/** 앱(토스·단독)이 화면 바깥에 한 번 두르는 공통 틀. PlatformProvider 안에 둔다 */
export function AppProviders({ api, useNavigator, clock, queryClient, sample, children }: AppProvidersProps) {
  const [client] = useState(() => queryClient ?? createQueryClient());
  const { capabilities, storage } = usePlatform();
  return (
    <QueryClientProvider client={client}>
      <ApiProvider value={api}>
        <ClockProvider value={clock ?? (() => new Date())}>
          <NavigatorProvider value={useNavigator}>
            <SampleProvider now={(clock ?? (() => new Date()))()} initial={sample} server={api.samples ? undefined : storage}>
              <HostNavigationProvider value={capabilities.hostNavigationBar}>
                {children}
                <ToastHost bottom={toastBottom} />
              </HostNavigationProvider>
            </SampleProvider>
          </NavigatorProvider>
        </ClockProvider>
      </ApiProvider>
    </QueryClientProvider>
  );
}
