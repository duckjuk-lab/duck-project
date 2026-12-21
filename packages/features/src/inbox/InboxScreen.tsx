import { useState } from 'react';
import { View } from 'react-native';
import { inboxTabs, keptInbox, timeAgo, type InboxKind } from '@dukbune/core';
import { usePlatform } from '@dukbune/platform';
import { ChipTabs, DividedRow, EmptyState, FlowHeader, FlowScaffold, HeaderIconButton, Text, TitleSub, space } from '@dukbune/ui';
import { useClock } from '../app/api';
import { LoadView, loadOf } from '../app/load';
import { routes, useNavigator, type AppRoute } from '../app/navigation';
import { useInbox } from '../app/server';

const knownRoutes = new Set<string>(Object.values(routes));

/**
 * 알림함: 종류 탭 + 목록 (서버 inbox_items, 90일까지). Flutter: inbox/presentation/inbox_screen.dart
 * 누르면 알림에 적힌 화면으로 간다 (앱에 있는 화면만).
 */
export function InboxScreen() {
  const nav = useNavigator();
  const now = useClock()();
  const { capabilities } = usePlatform();
  const inbox = useInbox();
  const [tab, setTab] = useState<InboxKind | 'all'>('all');
  const items = keptInbox(inbox.data ?? [], now).filter((i) => tab === 'all' || i.kind === tab);
  const load = loadOf(inbox);
  const trailing = capabilities.localNotifications ? <HeaderIconButton icon="settings" label="알림 설정" onPress={() => nav.push(routes.notificationSettings)} /> : null;

  return (
    <FlowScaffold header={<FlowHeader title="알림" onLeading={nav.back} trailing={trailing} />} fill>
      <View style={{ paddingVertical: space.s8 }}>
        <ChipTabs items={inboxTabs} value={tab} onChange={setTab} />
      </View>
      {load.state !== 'ready' ? (
        <LoadView load={load} />
      ) : items.length === 0 ? (
        <View style={{ paddingTop: space.s40 }}>
          <EmptyState emoji="baby-chick" title="새 알림이 없어요" message={'펫이 배고프거나 기프티콘이 오면\n여기서 알려드릴게요'} />
        </View>
      ) : (
        <View style={{ paddingHorizontal: space.s20 }}>
          {items.map((item, i) => {
            const route = item.route && knownRoutes.has(item.route) ? (item.route as AppRoute) : null;
            const meta = `${inboxTabs.find((t) => t.id === item.kind)?.label ?? '알림'} · ${timeAgo(item.at, now)}`;
            return (
              <DividedRow key={`${item.at.getTime()}-${i}`} onPress={route ? () => nav.push(route) : undefined} showDivider={i < items.length - 1} accessibilityLabel={`${meta.replace(' · ', ', ')}, ${item.title}, ${item.body}`}>
                <Text size="caption" weight="bold" color="sub" style={{ marginBottom: space.s4 }}>
                  {meta}
                </Text>
                <TitleSub title={item.title} sub={item.body} titleSize="subtitle" />
              </DividedRow>
            );
          })}
        </View>
      )}
    </FlowScaffold>
  );
}
