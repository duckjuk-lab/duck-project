import { useState } from 'react';
import { createMockApi } from '@dukbune/api';
import type { AppRoute } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { AppShell } from './AppShell';
import { withNetwork } from './network';
import { baseSeed, type Scenario } from './scenarios';

/**
 * 앱 하나. 칸마다 예시 데이터(가짜 API)와 화면 쌓기가 따로라 서로 영향을 주지 않는다.
 * 토스 채널이면 토스 앱이 그리는 위 내비게이션 바를 흉내 낸다 (화면은 자체 뒤로 버튼을 숨기므로).
 */
export function PreviewApp({ scenario, onRouteChange }: { scenario: Scenario; onRouteChange?: (route: AppRoute) => void }) {
  const [clock] = useState(() => {
    const { at } = scenario;
    return () => {
      const now = new Date();
      return at ? new Date(now.getFullYear(), now.getMonth(), now.getDate(), at.hour, at.minute) : now;
    };
  });
  const [seed] = useState(() => {
    if (!scenario.onboarded) return null;
    const base = baseSeed(clock());
    return scenario.seed?.(base, clock()) ?? base;
  });
  const [api] = useState(() => createMockApi({ ...seed?.api, clock, onboarded: scenario.onboarded, latency: 150 }));
  // 예시 데이터는 api 로 바로 만들고, 화면은 느림·끊김 흉내를 거친다
  const [netApi] = useState(() => withNetwork(api));
  const [platform] = useState(() => {
    const p = createMockPlatform({ channel: scenario.channel, appVersion: '0.1.0' });
    if (scenario.adsBlocked) {
      p.ads.isAvailable = async () => false;
      p.ads.showRewarded = async () => ({ rewarded: false, reason: 'unavailable' });
    }
    return p;
  });
  return <AppShell platform={platform} api={netApi} clock={clock} sample={seed?.sample} route={scenario.route} tab={scenario.tab} onboarded={scenario.onboarded} onRouteChange={onRouteChange} />;
}
