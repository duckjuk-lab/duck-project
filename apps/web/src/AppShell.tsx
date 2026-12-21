import { useEffect, useMemo, useRef, useState, type ComponentType, type ReactNode } from 'react';
import { Pressable, Text, View } from 'react-native';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import type { Api } from '@dukbune/api';
import { AppProviders, createQueryClient, routes, type AppRoute, type Navigator, type SampleState } from '@dukbune/features';
import { PlatformProvider, type Platform } from '@dukbune/platform';
import { colors } from '@dukbune/ui';
import { ModalHostContext } from './react-native-shim';
import type { Scenario } from './scenarios';
import { screenFor, tabRoot } from './screens';

const zeroInsets = { frame: { x: 0, y: 0, width: 390, height: 844 }, insets: { top: 0, left: 0, right: 0, bottom: 0 } };

interface AppShellProps {
  platform: Platform;
  api: Api;
  clock?: () => Date;
  sample?: Partial<SampleState>;
  route?: AppRoute;
  tab?: Scenario['tab'];
  onboarded: boolean;
  onRouteChange?: (route: AppRoute) => void;
  /** 위 막대 오른쪽 (테스트 사이트의 로그아웃) */
  barRight?: ReactNode;
  /** 브라우저 뒤로가기를 화면 뒤로가기로 쓴다 */
  browserBack?: boolean;
}

/** 화면 쌓기와 위 막대. 화면 모음(예시 데이터)과 테스트 사이트(개발 DB)가 같이 쓴다 */
export function AppShell({ platform, api, clock, sample, route = routes.root, tab, onboarded, onRouteChange, barRight, browserBack = false }: AppShellProps) {
  const [queryClient] = useState(() => createQueryClient());
  const [stack, setStack] = useState<AppRoute[]>([route]);
  const stackRef = useRef(stack);
  stackRef.current = stack;

  useEffect(() => {
    const top = stack[stack.length - 1];
    if (top) onRouteChange?.(top);
  }, [stack, onRouteChange]);

  // 테스트 사이트: 폰의 뒤로가기(브라우저 뒤로)가 앱을 떠나지 않고 앞 화면으로 가게 한다
  useEffect(() => {
    if (!browserBack) return;
    const on = (e: PopStateEvent) => {
      const depth = (e.state as { depth?: number } | null)?.depth ?? 0;
      setStack((s) => (depth + 1 < s.length ? s.slice(0, depth + 1) : s));
    };
    window.addEventListener('popstate', on);
    return () => window.removeEventListener('popstate', on);
  }, [browserBack]);

  const nav = useMemo<Navigator>(
    () => ({
      push: (r) => {
        if (browserBack) window.history.pushState({ depth: stackRef.current.length }, '');
        setStack((s) => [...s, r]);
      },
      reset: (r) => {
        if (browserBack) window.history.replaceState({ depth: 0 }, '');
        setStack([r]);
      },
      // 화면 하나만 연 칸에서 닫으면 앱의 첫 화면으로 간다
      back: () => (browserBack && stackRef.current.length > 1 ? window.history.back() : setStack((s) => (s.length > 1 ? s.slice(0, -1) : onboarded ? [routes.root] : s))),
      canGoBack: () => stackRef.current.length > 1,
    }),
    [onboarded, browserBack],
  );
  const useNav = useMemo(() => () => nav, [nav]);

  const screenAt = (r: AppRoute, i: number): ComponentType => (i === 0 && tab ? tabRoot(tab) : screenFor[r]);
  const [roots] = useState(() => new Map<string, ComponentType>());
  const component = (r: AppRoute, i: number) => {
    const key = `${i}:${r}`;
    if (!roots.has(key)) roots.set(key, screenAt(r, i));
    return roots.get(key)!;
  };

  return (
    <SafeAreaProvider initialMetrics={zeroInsets} style={{ flex: 1 }}>
      <PlatformProvider platform={platform}>
        <AppProviders api={api} useNavigator={useNav} queryClient={queryClient} clock={clock} sample={sample}>
          <View style={{ flex: 1, backgroundColor: colors.surface }}>
            <ModalHost>
              {platform.channel === 'toss' ? <TossNavBar canGoBack={stack.length > 1} onBack={nav.back} right={barRight} /> : null}
              {stack.map((r, i) => {
                const Screen = component(r, i);
                // 아래 화면은 숨겨 두고 상태를 유지한다 (앱에서 뒤로 오면 그대로인 것처럼)
                return (
                  <View key={`${i}:${r}`} style={{ flex: 1, display: i === stack.length - 1 ? 'flex' : 'none' }}>
                    <Screen />
                  </View>
                );
              })}
            </ModalHost>
          </View>
        </AppProviders>
      </PlatformProvider>
    </SafeAreaProvider>
  );
}

/** 토스 앱이 미니앱 위에 그리는 내비게이션 바 흉내 (모양은 대략) */
function TossNavBar({ canGoBack, onBack, right }: { canGoBack: boolean; onBack: () => void; right?: ReactNode }) {
  return (
    <View style={{ height: 48, flexDirection: 'row', alignItems: 'center', paddingHorizontal: 8, backgroundColor: colors.surface, borderBottomWidth: 1, borderBottomColor: colors.line }}>
      <Pressable accessibilityRole="button" accessibilityLabel="토스 뒤로가기" onPress={onBack} disabled={!canGoBack} style={{ width: 40, height: 40, alignItems: 'center', justifyContent: 'center', opacity: canGoBack ? 1 : 0.25 }}>
        <Text style={{ fontSize: 22, color: colors.ink }}>‹</Text>
      </Pressable>
      <Text style={{ flex: 1, fontSize: 16, fontWeight: '700', color: colors.ink }}>덕분에</Text>
      {right ?? (
        <View style={{ flexDirection: 'row', alignItems: 'center', borderWidth: 1, borderColor: colors.line, borderRadius: 999, paddingHorizontal: 10, height: 30, gap: 12 }}>
          <Text style={{ fontSize: 16, color: colors.ink }}>⋯</Text>
          <Text style={{ fontSize: 14, color: colors.ink }}>✕</Text>
        </View>
      )}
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
