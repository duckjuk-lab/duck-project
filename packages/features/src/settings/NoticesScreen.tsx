import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { noticeKinds, noticeLabel, type NoticeKind } from '@dukbune/core';
import { ChipTabs, EmptyState, FlowScaffold, space, Text } from '@dukbune/ui';
import { loadOf, LoadView } from '../app/load';
import { useNavigator } from '../app/navigation';
import { useNotices } from '../app/server';
import { Expandable } from '../my/parts';

const filters: readonly { id: NoticeKind | 'all'; label: string }[] = [{ id: 'all', label: '전체' }, ...noticeKinds];

/** 공지사항. Flutter: settings/presentation/notices_screen.dart (서버 notices) */
export function NoticesScreen() {
  const nav = useNavigator();
  const notices = useNotices();
  const [kind, setKind] = useState<NoticeKind | 'all'>('all');
  const items = (notices.data ?? []).filter((n) => kind === 'all' || n.kind === kind);
  const kindLabel = filters.find((f) => f.id === kind)?.label ?? '';

  const load = loadOf(notices);

  return (
    <FlowScaffold title="공지사항" onLeading={() => nav.back()}>
      <ScrollView contentContainerStyle={{ paddingBottom: space.s32 }}>
        <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s8 }}>
          <ChipTabs items={filters} value={kind} onChange={setKind} />
        </View>
        {load.state !== 'ready' ? (
          <LoadView load={load} />
        ) : items.length === 0 ? (
          <EmptyState art="megaphone" title={kind === 'all' ? '아직 공지가 없어요' : `아직 ${kindLabel} 공지가 없어요`} />
        ) : (
          items.map((n, i) => (
            <Expandable
              key={`${n.publishedAt.getTime()}-${i}`}
              title={n.title}
              meta={`${noticeLabel(n.kind)} · ${n.publishedAt.getFullYear()}.${n.publishedAt.getMonth() + 1}.${n.publishedAt.getDate()}`}
            >
              <Text color="sub" leading="normal" keepAll>
                {n.body}
              </Text>
            </Expandable>
          ))
        )}
      </ScrollView>
    </FlowScaffold>
  );
}
