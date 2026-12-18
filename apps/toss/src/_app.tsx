import React, { type PropsWithChildren } from 'react';
import { AppsInToss } from '@apps-in-toss/framework';
import type { InitialProps } from '@granite-js/react-native';
import { PlatformProvider } from '@dukbune/platform';
import { context } from '../require.context';
import { tossPlatform } from './adapters';

function AppContainer({ children }: PropsWithChildren<InitialProps>) {
  return <PlatformProvider platform={tossPlatform}>{children}</PlatformProvider>;
}

export default AppsInToss.registerApp(AppContainer, { context });
