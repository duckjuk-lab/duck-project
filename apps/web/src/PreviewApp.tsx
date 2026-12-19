import { useEffect, useMemo, useRef, useState, type ComponentType, type ReactNode } from 'react';
import { ActivityIndicator, Pressable, Text, View } from 'react-native';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { createMockApi } from '@dukbune/api';
import { AppProviders, createQueryClient, type AppRoute, type Navigator } from '@dukbune/features';
import { createMockPlatform, PlatformProvider } from '@dukbune/platform';
import { colors } from '@dukbune/ui';
import { withNetwork } from './network';
import type { Scenario } from './scenarios';
import { ModalHostContext } from './react-native-shim';
import { screenFor, tabRoot } from './screens';

const zeroInsets = { frame: { x: 0, y: 0, width: 390, height: 844 }, insets: { top: 0, left: 0, right: 0, bottom: 0 } };

/**
 * 앱 하나. 칸마다 예시 데이터(가짜 API)와 화면 쌓기가 따로라 서로 영향을 주지 않는다.
 * 토스 채널이면 토스 앱이 그리는 위 내비게이션 바를 흉내 낸다 (화면은 자체 뒤로 버튼을 숨기므로).
 */
export function PreviewApp({ scenario, onRouteChange }: { scenario: Scenario; onRouteChange?: (route: AppRoute) => void }) {
  const [api] = useState(() => createMockApi({ onboarded: scenario.onboarded, latency: 150, seedLedger: scenario.seedLedger }));
  // 예시 데이터는 api 로 바로 만들고, 화면은 느림·끊김 흉내를 거친다
  const [netApi] = useState(() => withNetwork(api));
  const [platform] = useState(() => {
    const p = createMockPlatform({ channel: scenario.channel, appVersion: '웹 미리보기' });
    if (scenario.adsBlocked) {
      p.ads.isAvailable = async () => false;
      p.ads.showRewarded = async () => ({ rewarded: false, reason: 'unavailable' });
    }
    return p;
  });
  const [queryClient] = useState(() => createQueryClient());
  const [ready, setReady] = useState(!scenario.setup);
  const [stack, setStack] = useState<AppRoute[]>([scenario.route]);
  const stackRef = useRef(stack);
  stackRef.current = stack;

  // 예시 데이터는 한 번만 만든다 (개발 모드는 effect 를 두 번 돌려 출석이 이미 됐다고 끊긴다)
  const setupRun = useRef<Promise<unknown> | null>(null);
  useEffect(() => {
    if (!scenario.setup) return;
    let alive = true;
    setupRun.current ??= scenario.setup(api, platform).catch(() => undefined);
    void setupRun.current.finally(() => alive && setReady(true));
    return () => {
      alive = false;
    };
  }, [api, platform, scenario]);

  useEffect(() => {
    const top = stack[stack.length - 1];
    if (top) onRouteChange?.(top);
  }, [stack, onRouteChange]);

  const nav = useMemo<Navigator>(
    () => ({
      push: (r) => setStack((s) => [...s, r]),
      reset: (r) => setStack([r]),
      back: () => setStack((s) => (s.length > 1 ? s.slice(0, -1) : s)),
      canGoBack: () => stackRef.current.length > 1,
    }),
    [],
  );
  const useNav = useMemo(() => () => nav, [nav]);

  const screenAt = (route: AppRoute, i: number): ComponentType => (i === 0 && scenario.tab ? tabRoot(scenario.tab) : screenFor[route]);
  const [roots] = useState(() => new Map<string, ComponentType>());
  const component = (route: AppRoute, i: number) => {
    const key = `${i}:${route}`;
    if (!roots.has(key)) roots.set(key, screenAt(route, i));
    return roots.get(key)!;
  };

  return (
    <SafeAreaProvider initialMetrics={zeroInsets} style={{ flex: 1 }}>
      <PlatformProvider platform={platform}>
        <AppProviders api={netApi} useNavigator={useNav} queryClient={queryClient}>
          <View style={{ flex: 1, backgroundColor: colors.surface }}>
            <ModalHost>
            {scenario.channel === 'toss' ? <TossNavBar canGoBack={stack.length > 1} onBack={nav.back} /> : null}
            {ready ? (
              stack.map((route, i) => {
                const Screen = component(route, i);
                // 아래 화면은 숨겨 두고 상태를 유지한다 (앱에서 뒤로 오면 그대로인 것처럼)
                return (
                  <View key={`${i}:${route}`} style={{ flex: 1, display: i === stack.length - 1 ? 'flex' : 'none' }}>
                    <Screen />
                  </View>
                );
              })
            ) : (
              <ActivityIndicator style={{ marginTop: 80 }} color={colors.primary} />
            )}
            </ModalHost>
          </View>
        </AppProviders>
      </PlatformProvider>
    </SafeAreaProvider>
  );
}

/** 토스 앱이 미니앱 위에 그리는 내비게이션 바 흉내 (모양은 대략) */
function TossNavBar({ canGoBack, onBack }: { canGoBack: boolean; onBack: () => void }) {
  return (
    <View style={{ height: 48, flexDirection: 'row', alignItems: 'center', paddingHorizontal: 8, backgroundColor: colors.surface, borderBottomWidth: 1, borderBottomColor: colors.line }}>
      <Pressable accessibilityRole="button" accessibilityLabel="토스 뒤로가기" onPress={onBack} disabled={!canGoBack} style={{ width: 40, height: 40, alignItems: 'center', justifyContent: 'center', opacity: canGoBack ? 1 : 0.25 }}>
        <Text style={{ fontSize: 22, color: colors.ink }}>‹</Text>
      </Pressable>
      <Text style={{ flex: 1, fontSize: 16, fontWeight: '700', color: colors.ink }}>덕분에</Text>
      <View style={{ flexDirection: 'row', alignItems: 'center', borderWidth: 1, borderColor: colors.line, borderRadius: 999, paddingHorizontal: 10, height: 30, gap: 12 }}>
        <Text style={{ fontSize: 16, color: colors.ink }}>⋯</Text>
        <Text style={{ fontSize: 14, color: colors.ink }}>✕</Text>
      </View>
    </View>
  );
}

/** 시트·확인 창이 폰 틀 안에 뜨도록 화면 위에 자리를 둔다 (react-native-shim 의 Modal) */
function ModalHost({ children }: { children: ReactNode }) {
  const [host, setHost] = useState<HTMLElement | null>(null);
  return (
    <ModalHostContext.Provider value={host}>
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', position: 'relative', minHeight: 0 }}>
        {children}
        <div ref={setHost} style={{ position: 'absolute', inset: 0, pointerEvents: 'none', zIndex: 1000 }} />
      </div>
    </ModalHostContext.Provider>
  );
}
