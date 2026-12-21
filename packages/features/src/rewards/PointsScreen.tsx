import { useState } from 'react';
import { View } from 'react-native';
import { clockLabel, dayHeading, expiringPoints, formatNumber, formatPoint, type PointEntry } from '@dukbune/core';
import { ChipTabs, CountUp, EmptyState, FlowScaffold, SmallPrimaryButton, Text, TitleSub, colors, radius, space, stroke } from '@dukbune/ui';
import { useClock } from '../app/api';
import { LoadView, loadOf } from '../app/load';
import { routes, useNavigator } from '../app/navigation';
import { useWallet } from '../app/server';
import { useGoTab } from '../app/tabs';
import { useSampleStore } from '../sample/store';

type Filter = 'all' | 'earned' | 'spent';
const filters: readonly { id: Filter; label: string }[] = [
  { id: 'all', label: '전체' },
  { id: 'earned', label: '적립' },
  { id: 'spent', label: '사용' },
];

/**
 * 포인트 내역. Flutter: rewards/presentation/points_screen.dart
 * 잔액·내역은 서버 원장(wallet_ledger) 그대로. 최근 200건까지 보여 준다.
 * 곧 사라질 포인트는 내역으로 앱이 계산한다 (expiringPoints).
 */
export function PointsScreen() {
  const nav = useNavigator();
  const goTab = useGoTab();
  const sample = useSampleStore();
  const now = useClock()();
  const wallet = useWallet();
  const [filter, setFilter] = useState<Filter>('all');
  const load = loadOf(wallet);
  if (load.state !== 'ready' || !wallet.data) {
    return (
      <FlowScaffold title="포인트 내역" onLeading={nav.back} fill>
        <LoadView load={load} />
      </FlowScaffold>
    );
  }
  const { points, history, monthEarned, monthSpent } = wallet.data;
  // 지금 포인트로 바꿀 수 있는 상품만 먼저 보여 준다
  const useBeforeExpiry = () => {
    sample.setState({ affordableOnly: true });
    nav.push(routes.products);
  };
  const expiring = expiringPoints({ balance: points, history, now, windowDays: expiringWindowDays });
  const entries = history.filter((e) => (filter === 'all' ? true : filter === 'earned' ? e.points > 0 : e.points < 0));

  // 날짜별로 묶는다 (내역은 최근 것이 앞)
  const groups: { heading: string; items: PointEntry[] }[] = [];
  for (const e of entries) {
    const heading = dayHeading(e.at, now);
    const last = groups[groups.length - 1];
    if (last && last.heading === heading) last.items.push(e);
    else groups.push({ heading, items: [e] });
  }
  const spent = filter === 'spent';

  return (
    <FlowScaffold title="포인트 내역" onLeading={nav.back}>
      <View style={{ paddingTop: space.s8, paddingBottom: space.s40 }}>
        <View style={{ marginHorizontal: space.s20, marginBottom: space.s20, padding: space.cardPad, borderRadius: radius.cardLg, backgroundColor: colors.bg }}>
          <Text weight="semibold" color="sub">
            내 포인트
          </Text>
          <CountUp value={points}>
            {(n) => (
              <Text size="display2" weight="heavy" style={{ marginTop: space.s2 }} accessibilityLabel={`${formatNumber(points)}포인트`} testID="points-balance">
                {formatPoint(n)}
              </Text>
            )}
          </CountUp>
          <Text size="label" weight="semibold" color="sub" keepAll style={{ marginTop: space.s12 }} testID="points-month">
            {`${now.getMonth() + 1}월 적립 +${formatPoint(monthEarned)} · 사용 −${formatPoint(monthSpent)}`}
          </Text>
        </View>
        {/* 곧 사라질 포인트는 맨 위에 고정하고 바로 바꾸러 가게 한다 */}
        {expiring ? (
          <View style={{ marginHorizontal: space.s20, marginBottom: space.s20, paddingVertical: space.s14, paddingLeft: space.s16, paddingRight: space.s12, borderRadius: radius.tile, backgroundColor: colors.wrongTint, flexDirection: 'row', alignItems: 'center' }} testID="points-expiring">
            <View style={{ flex: 1, marginRight: space.s8 }}>
              <TitleSub title={`${formatPoint(expiring.points)}가 ${expiring.on.getMonth() + 1}월 ${expiring.on.getDate()}일에 사라져요`} sub="포인트는 모은 날부터 1년 동안 쓸 수 있어요" titleSize="body" titleWeight="heavy" titleColor="wrongText" />
            </View>
            <SmallPrimaryButton label="소멸 전에 바꾸기" onPress={useBeforeExpiry} />
          </View>
        ) : null}
        <ChipTabs items={filters} value={filter} onChange={setFilter} />
        {groups.length === 0 ? (
          <EmptyState
            emoji="money-bag"
            title={spent ? '아직 쓴 포인트가 없어요' : '아직 내역이 없어요'}
            message={spent ? '모은 포인트로 기프티콘을 바꿔 보세요' : '출석·퀴즈·광고로 포인트를 모아 보세요'}
            actionLabel={spent ? '교환소 보기' : '포인트 모으러 가기'}
            onAction={() => (spent ? nav.push(routes.products) : goTab('benefit'))}
          />
        ) : (
          groups.map((g) => (
            <View key={g.heading} style={{ paddingHorizontal: space.s20, paddingTop: space.s24 }}>
              <Text size="label" weight="bold" color="sub" accessibilityRole="header">
                {g.heading}
              </Text>
              {g.items.map((e, i) => (
                <View
                  key={`${e.at.getTime()}-${i}`}
                  accessible
                  accessibilityLabel={`${e.title}, ${formatPoint(Math.abs(e.points))} ${e.points > 0 ? '적립' : '사용'}, ${clockLabel(e.at)}${e.detail ? `, ${e.detail}` : ''}`}
                  style={{ flexDirection: 'row', alignItems: 'center', paddingVertical: space.s14, borderBottomWidth: i === g.items.length - 1 ? 0 : stroke.line, borderBottomColor: colors.line }}
                >
                  <View style={{ flex: 1 }}>
                    <TitleSub title={e.title} sub={e.detail ? `${clockLabel(e.at)} · ${e.detail}` : clockLabel(e.at)} />
                  </View>
                  <Text size="subtitle" weight="heavy" color={e.points > 0 ? 'primaryStrong' : 'ink'}>
                    {`${e.points > 0 ? '+' : '−'}${formatPoint(Math.abs(e.points))}`}
                  </Text>
                </View>
              ))}
            </View>
          ))
        )}
      </View>
    </FlowScaffold>
  );
}

/** 이 날 안에 사라질 포인트를 미리 알린다 (MY 도 같은 값) */
export const expiringWindowDays = 60;
