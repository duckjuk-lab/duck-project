import { View } from 'react-native';
import { EmptyState, FlowScaffold, Text, space } from '@dukbune/ui';
import { LoadView, loadOf } from '../app/load';
import { useNavigator } from '../app/navigation';
import { useNotices } from '../app/server';
import { Expandable } from '../my/parts';

/** 공지사항: 눌러서 펼쳐 본다. Flutter: settings/presentation/notices_screen.dart */
export function NoticesScreen() {
  const nav = useNavigator();
  const notices = useNotices();
  const load = loadOf(notices);
  const items = [...(notices.data ?? [])].sort((a, b) => b.publishedAt.getTime() - a.publishedAt.getTime());
  return (
    <FlowScaffold title="공지사항" onLeading={nav.back} fill>
      {load.state !== 'ready' ? (
        <LoadView load={load} />
      ) : items.length === 0 ? (
        <EmptyState emoji="baby-chick" title="아직 공지가 없어요" />
      ) : (
        <View style={{ paddingHorizontal: space.s20 }}>
          {items.map((n, i) => (
            <Expandable key={`${n.publishedAt.getTime()}-${i}`} title={n.title} below={`${n.publishedAt.getFullYear()}.${n.publishedAt.getMonth() + 1}.${n.publishedAt.getDate()}`}>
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
