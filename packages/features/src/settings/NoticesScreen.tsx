import { useState } from 'react';
import { View } from 'react-native';
import { noticeKinds, noticeLabel, type NoticeKind } from '@dukbune/core';
import { ChipTabs, EmptyState, FlowScaffold, Text, space } from '@dukbune/ui';
import { LoadView, loadOf } from '../app/load';
import { useNavigator } from '../app/navigation';
import { useNotices } from '../app/server';
import { Expandable } from '../my/parts';

const filters = [{ id: 'all' as const, label: '전체' }, ...noticeKinds];

/** 공지사항: 종류를 고르고, 눌러서 펼쳐 본다. Flutter: settings/presentation/notices_screen.dart */
export function NoticesScreen() {
  const nav = useNavigator();
  const notices = useNotices();
  const load = loadOf(notices);
  const [kind, setKind] = useState<NoticeKind | 'all'>('all');
  const items = (notices.data ?? []).filter((n) => kind === 'all' || n.kind === kind).sort((a, b) => b.publishedAt.getTime() - a.publishedAt.getTime());
  return (
    <FlowScaffold title="공지사항" onLeading={nav.back} fill>
      <View style={{ paddingVertical: space.s8 }}>
        <ChipTabs items={filters} value={kind} onChange={setKind} />
      </View>
      {load.state !== 'ready' ? (
        <LoadView load={load} />
      ) : items.length === 0 ? (
        <EmptyState emoji="baby-chick" title={kind === 'all' ? '아직 공지가 없어요' : `아직 ${noticeLabel(kind)} 공지가 없어요`} />
      ) : (
        <View style={{ paddingHorizontal: space.s20 }}>
          {items.map((n, i) => (
            // 확률 변경은 적용 3일 전에 알리는 공지라 눈에 띄게
            <Expandable key={`${n.publishedAt.getTime()}-${i}`} above={noticeLabel(n.kind)} aboveColor={n.kind === 'odds_change' ? 'wrongText' : 'sub'} title={n.title} below={`${n.publishedAt.getFullYear()}.${n.publishedAt.getMonth() + 1}.${n.publishedAt.getDate()}`}>
              <Text color="sub" leading="relaxed" keepAll>
                {n.body}
              </Text>
            </Expandable>
          ))}
        </View>
      )}
    </FlowScaffold>
  );
}
