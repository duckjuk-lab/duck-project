import { useState } from 'react';
import { ScrollView, View } from 'react-native';
import { clockLabel, dayHeading, expiringPoints, formatNumber, type PointEntry } from '@dukbune/core';
import { ChipTabs, colors, EmptyState, FlowScaffold, PrimaryCta, radius, space, Text } from '@dukbune/ui';
import { useClock } from '../app/api';
import { loadOf, LoadView } from '../app/load';
import { useNavigator } from '../app/navigation';
import { useTabs } from '../app/tabs';
import { useWallet } from '../app/server';

type Filter = 'all' | 'earned' | 'spent';
const filters: readonly { id: Filter; label: string }[] = [
  { id: 'all', label: '전체' },
  { id: 'earned', label: '적립' },
  { id: 'spent', label: '사용' },
];

/**
 * 포인트 내역. Flutter: rewards/presentation/points_screen.dart
 * 잔액·내역은 서버 원장(wallet_ledger) 그대로. 최근 200건까지 보여 준다.
 * 곧 사라질 포인트는 내역으로 앱이 계산한다 (expiringPoints). 빠진 것: '소멸 전에 바꾸기'(교환 플래그 뒤)
 */
export function PointsScreen() {
  const nav = useNavigator();
  const tabs = useTabs();
  const clock = useClock();
  const now = clock();
  const wallet = useWallet();
  const [filter, setFilter] = useState<Filter>('all');
  const expiring = wallet.data ? expiringPoints({ balance: wallet.data.points, history: wallet.data.history, now }) : null;
  const entries = (wallet.data?.history ?? []).filter((e) => (filter === 'all' ? true : filter === 'earned' ? e.points > 0 : e.points < 0));

  // 날짜별로 묶는다 (내역은 최근 것이 앞)
  const groups: { heading: string; items: PointEntry[] }[] = [];
  for (const e of entries) {
    const heading = dayHeading(e.at, now);
    const last = groups[groups.length - 1];
    if (last && last.heading === heading) last.items.push(e);
    else groups.push({ heading, items: [e] });
  }

  const goEarn = () => {
    nav.back();
    tabs?.select('benefit');
  };

  const load = loadOf(wallet);
  if (load.state !== 'ready') {
    return (
      <FlowScaffold title="포인트 내역" onLeading={() => nav.back()}>
        <LoadView load={load} />
      </FlowScaffold>
    );
  }

  return (
    <FlowScaffold title="포인트 내역" onLeading={() => nav.back()}>
      <ScrollView contentContainerStyle={{ paddingBottom: space.s32 }}>
        <View style={{ paddingHorizontal: space.s20, paddingTop: space.s8, paddingBottom: space.s20 }}>
          <Text weight="bold" color="sub">
            내 포인트
          </Text>
          <Text size="display" weight="bold" style={{ marginTop: space.s4 }} testID="points-balance">
            {`${formatNumber(wallet.data?.points ?? 0)}P`}
          </Text>
          <Text
            size="label"
            color="sub"
            style={{ marginTop: space.s6 }}
            accessibilityLabel={`${now.getMonth() + 1}월에 ${formatNumber(wallet.data?.monthEarned ?? 0)}P 적립, ${formatNumber(wallet.data?.monthSpent ?? 0)}P 사용`}
          >
            {`${now.getMonth() + 1}월 적립 +${formatNumber(wallet.data?.monthEarned ?? 0)}P · 사용 −${formatNumber(wallet.data?.monthSpent ?? 0)}P`}
          </Text>
          <Text size="caption" color="sub" style={{ marginTop: space.s4 }}>
            포인트는 모은 날부터 1년 동안 쓸 수 있어요
          </Text>
        </View>
        {expiring ? (
          <View style={{ marginHorizontal: space.s20, marginBottom: space.s16, padding: space.s16, borderRadius: radius.card, backgroundColor: colors.wrongTint }} testID="points-expiring">
            <Text weight="bold" color="danger">
              {`${formatNumber(expiring.points)}P가 ${expiring.on.getMonth() + 1}월 ${expiring.on.getDate()}일부터 사라져요`}
            </Text>
            <Text size="caption" color="sub" style={{ marginTop: space.s4 }}>
              오래 모은 포인트부터 써요. 사라지기 전에 써 주세요
            </Text>
          </View>
        ) : null}
        <View style={{ height: space.s8, backgroundColor: colors.bg }} />
        <View style={{ paddingHorizontal: space.s20, paddingTop: space.s16 }}>
          <ChipTabs items={filters} value={filter} onChange={setFilter} />
        </View>
        {groups.length === 0 ? (
          <EmptyState
            art="coin"
            title={filter === 'spent' ? '아직 쓴 포인트가 없어요' : '아직 내역이 없어요'}
            message={filter === 'spent' ? undefined : '출석·퀴즈로 포인트를 모아 보세요'}
            action={filter === 'spent' ? undefined : <PrimaryCta label="포인트 모으러 가기" onPress={goEarn} />}
          />
        ) : (
          groups.map((g) => (
            <View key={g.heading} style={{ paddingHorizontal: space.s20, paddingTop: space.s20 }}>
              <Text size="label" weight="bold" color="sub" accessibilityRole="header">
                {g.heading}
              </Text>
              {g.items.map((e, i) => (
                <View
                  key={`${e.at.getTime()}-${i}`}
                  accessible
                  accessibilityLabel={`${e.title}, ${formatNumber(Math.abs(e.points))}P ${e.points > 0 ? '적립' : '사용'}, ${clockLabel(e.at)}${e.detail ? `, ${e.detail}` : ''}`}
                  style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s14, borderBottomWidth: i === g.items.length - 1 ? 0 : 1, borderBottomColor: colors.line }}
                >
                  <View style={{ flex: 1 }}>
                    <Text size="body" weight="bold">
                      {e.title}
                    </Text>
                    <Text size="caption" color="sub" style={{ marginTop: space.s2 }}>
                      {e.detail ? `${clockLabel(e.at)} · ${e.detail}` : clockLabel(e.at)}
                    </Text>
                  </View>
                  <Text size="body" weight="bold" color={e.points > 0 ? 'primaryStrong' : 'ink'}>
                    {`${e.points > 0 ? '+' : '−'}${formatNumber(Math.abs(e.points))}P`}
                  </Text>
                </View>
              ))}
            </View>
          ))
        )}
        <View style={{ height: radius.card }} />
      </ScrollView>
    </FlowScaffold>
  );
}
