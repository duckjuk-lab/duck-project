import React, { type PropsWithChildren } from 'react';
import { AppsInToss } from '@apps-in-toss/framework';
import type { InitialProps } from '@granite-js/react-native';
import { AppProviders } from '@dukbune/features';
import { PlatformProvider } from '@dukbune/platform';
import { context } from '../require.context';
import { tossApi } from './adapters/api';
import { tossPlatform } from './adapters';
import { useTossNavigator } from './adapters/navigation';

function AppContainer({ children }: PropsWithChildren<InitialProps>) {
  return (
    <PlatformProvider platform={tossPlatform}>
      <AppProviders api={tossApi} useNavigator={useTossNavigator}>
        {children}
      </AppProviders>
    </PlatformProvider>
  );
}

export default AppsInToss.registerApp(AppContainer, { context });
