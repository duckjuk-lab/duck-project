import { createContext, type ReactNode, useContext, useEffect, useState } from 'react';
import { View } from 'react-native';
import { usePlatform } from '@dukbune/platform';
import { useSample, useSampleStore, type PetSection } from '../sample/store';
import { routes, useNavigator } from './navigation';
import { colors, TabBar } from '@dukbune/ui';

export type TabId = 'home' | 'benefit' | 'pet' | 'my';

export const tabs: readonly { id: TabId; label: string; icon: 'home' | 'gift' | 'paw' | 'person' }[] = [
  { id: 'home', label: '홈', icon: 'home' },
  { id: 'benefit', label: '혜택', icon: 'gift' },
  { id: 'pet', label: '펫', icon: 'paw' },
  { id: 'my', label: 'MY', icon: 'person' },
];

const TabsContext = createContext<{ current: TabId; select: (id: TabId) => void } | null>(null);

/** 탭 안에 있으면 탭 바꾸기, 아니면 null (단독 화면) */
export function useTabs() {
  return useContext(TabsContext);
}

/** 어느 화면에서든 그 탭으로. 위에 쌓인 화면이면 다 닫고 간다 */
export function useGoTab(): (id: TabId) => void {
  const inTabs = useTabs();
  const nav = useNavigator();
  const sample = useSampleStore();
  return (id) => {
    if (inTabs) return inTabs.select(id);
    sample.setState({ pendingTab: id });
    nav.reset(routes.root);
  };
}

/** 펫 탭을 열고 그 자리까지 내려간다 (오늘 할 일·걸음 보상은 첫 화면 아래에 있다) */
export function useGoPetSection(): (section: PetSection) => void {
  const goTab = useGoTab();
  const sample = useSampleStore();
  return (petSection) => {
    sample.setState({ petSection });
    goTab('pet');
  };
}

/**
 * 하단 탭: 홈 / 혜택 / 펫 / MY. Flutter: app/shell.dart
 * 탭은 한 화면 안에서 바꾼다 (라우트 이동이 아니라서 뒤로 가기가 쌓이지 않는다). 한 번 연 탭은 상태를 유지한다.
 */
export function MainTabs({ screens, initial = 'home' }: { screens: Record<TabId, () => ReactNode>; initial?: TabId }) {
  const [current, setCurrent] = useState<TabId>(initial);
  const [opened, setOpened] = useState<ReadonlySet<TabId>>(new Set([initial]));
  const { capabilities } = usePlatform();
  const sample = useSampleStore();
  const pending = useSample((s) => s.pendingTab);
  useEffect(() => {
    if (!pending) return;
    sample.setState({ pendingTab: null });
    setCurrent(pending);
    setOpened((o) => new Set([...o, pending]));
  }, [pending, sample]);
  const select = (id: TabId) => {
    setCurrent(id);
    setOpened((o) => (o.has(id) ? o : new Set([...o, id])));
  };
  return (
    <TabsContext.Provider value={{ current, select }}>
      <View style={{ flex: 1, backgroundColor: colors.surface }}>
        {tabs.map((t) =>
          opened.has(t.id) ? (
            <View key={t.id} style={{ flex: 1, display: t.id === current ? 'flex' : 'none' }}>
              {screens[t.id]()}
            </View>
          ) : null,
        )}
        <TabBar tabs={tabs} value={current} onChange={select} floating={capabilities.floatingTabBar} />
      </View>
    </TabsContext.Provider>
  );
}
