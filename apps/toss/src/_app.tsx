import React, { type PropsWithChildren } from 'react';
import { AppsInToss } from '@apps-in-toss/framework';
import type { InitialProps } from '@granite-js/react-native';
import { AppProviders } from '@dukbune/features';
import { PlatformProvider } from '@dukbune/platform';
import { context } from '../require.context';
import { tossRuntime } from './adapters';
import { useTossNavigator } from './adapters/navigation';
import { TossSessionGate } from './session';

function AppContainer({ children }: PropsWithChildren<InitialProps>) {
  return (
    <PlatformProvider platform={tossRuntime.platform}>
      <TossSessionGate client={tossRuntime.client}>
        <AppProviders api={tossRuntime.api} useNavigator={useTossNavigator}>
          {children}
        </AppProviders>
      </TossSessionGate>
    </PlatformProvider>
  );
}

export default AppsInToss.registerApp(AppContainer, { context });
