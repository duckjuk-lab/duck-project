import React from 'react';
import { render } from '@testing-library/react-native';
import { createMockApi, type Api } from '@dukbune/api';
import { AppProviders, createQueryClient, type AppRoute, type Navigator, type SampleState } from '@dukbune/features';
import { createMockPlatform, PlatformProvider, type Platform } from '@dukbune/platform';

/** 화면 하나를 앱 틀(플랫폼·API·이동) 안에서 그린다. 이동은 moves 에 기록만 한다 */
export function renderApp(ui: React.ReactElement, options: { api?: Api; clock?: () => Date; platform?: Platform; sample?: Partial<SampleState> } = {}) {
  const clock = options.clock ?? (() => new Date(2026, 11, 18, 12));
  const api = options.api ?? createMockApi({ clock });
  const moves: string[] = [];
  const nav: Navigator = {
    push: (r: AppRoute) => moves.push(`push ${r}`),
    reset: (r: AppRoute) => moves.push(`reset ${r}`),
    back: () => moves.push('back'),
    canGoBack: () => true,
  };
  const useNav = () => nav;
  render(
    <PlatformProvider platform={options.platform ?? createMockPlatform({ channel: 'toss' })}>
      <AppProviders api={api} useNavigator={useNav} clock={clock} queryClient={createQueryClient()} sample={options.sample}>
        {ui}
      </AppProviders>
    </PlatformProvider>,
  );
  return { moves, api };
}
