import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { inboxKeepDays, inboxTabs, keptInbox, timeAgo, type InboxKind } from '@dukbune/core';
import { ArtTile, ChipTabs, EmptyState, FlowScaffold, space, TapOrView, Text, type ArtName, type ColorName } from '@dukbune/ui';
import { useClock } from '../app/api';
import { loadOf, LoadView } from '../app/load';
import { routes, useNavigator, type AppRoute } from '../app/navigation';
import { useInbox } from '../app/server';

/** 알림 종류를 그림으로 먼저 알아본다 */
const kindArts: Record<InboxKind, { art: ArtName; tile: ColorName }> = {
  pet: { art: 'food', tile: 'primaryTint' },
  reward: { art: 'gift', tile: 'tileYellow' },
  exchange: { art: 'coin', tile: 'tileMint' },
  notice: { art: 'megaphone', tile: 'tileSky' },
};

const knownRoutes = new Set<string>(Object.values(routes));

/**
 * 알림함. Flutter: inbox/presentation/inbox_screen.dart
 * 서버 inbox_items 를 90일까지 보여 준다. 누르면 알림에 적힌 화면으로 간다 (앱에 있는 화면만).
 * 빠진 것: 알림 설정 이동(기기 알림을 쓰는 앱만, 미니앱은 토스가 보낸다)
 */
export function InboxScreen() {
  const nav = useNavigator();
  const clock = useClock();
  const now = clock();
  const inbox = useInbox();
  const [tab, setTab] = useState<InboxKind | 'all'>('all');
  const items = keptInbox(inbox.data ?? [], now).filter((i) => tab === 'all' || i.kind === tab);

  const load = loadOf(inbox);

  return (
    <FlowScaffold title="알림" onLeading={() => nav.back()}>
      <ScrollView contentContainerStyle={{ paddingBottom: space.s32 }}>
        <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s8 }}>
          <ChipTabs items={inboxTabs} value={tab} onChange={setTab} />
        </View>
        {load.state !== 'ready' ? (
          <LoadView load={load} />
        ) : items.length === 0 ? (
          <EmptyState art="bell" title="새 알림이 없어요" message={'펫이 배고프거나 보상이 생기면\n여기서 알려드릴게요'} />
        ) : (
          items.map((item, i) => {
            const route = item.route && knownRoutes.has(item.route) ? (item.route as AppRoute) : null;
            return (
              <TapOrView
                key={`${item.at.getTime()}-${i}`}
                onPress={route ? () => nav.push(route) : undefined}
                accessibilityLabel={`${inboxTabs.find((t) => t.id === item.kind)?.label ?? '알림'}, ${item.title}, ${item.body}, ${timeAgo(item.at, now)}`}
                style={{ paddingHorizontal: space.s20, paddingVertical: space.s16, flexDirection: 'row' }}
              >
                <ArtTile art={kindArts[item.kind].art} color={kindArts[item.kind].tile} />
                <View style={{ flex: 1, marginLeft: space.s12 }}>
                  <View style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
                    <Text size="caption" color="sub">
                      {inboxTabs.find((t) => t.id === item.kind)?.label ?? ''}
                    </Text>
                    <Text size="caption" color="sub">
                      {timeAgo(item.at, now)}
                    </Text>
                  </View>
                  <Text size="body" weight="bold" style={{ marginTop: space.s4 }}>
                    {item.title}
                  </Text>
                  <Text color="sub" leading="normal" keepAll style={{ marginTop: space.s2 }}>
                    {item.body}
                  </Text>
                </View>
              </TapOrView>
            );
          })
        )}
        <Text size="caption" color="sub" align="center" style={{ marginTop: space.s24 }}>
          {`알림은 ${inboxKeepDays}일 동안 보관해요`}
        </Text>
      </ScrollView>
    </FlowScaffold>
  );
}
