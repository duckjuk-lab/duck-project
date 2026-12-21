import React from 'react';
import { screen, waitFor } from '@testing-library/react-native';
import { createMockApi, type Api, type RedemptionRecord } from '@dukbune/api';
import { BenefitScreen, CouponsScreen, HomeScreen, MyScreen, PointStationScreen, useSampleActions } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { renderApp } from '../testing/renderApp';

/** 진짜 서버에 붙은 앱: 예시 데이터(api.samples)가 없다. 받은 적 없는 것을 보여 주면 안 된다 */
const now = new Date(2026, 11, 18, 12);
const clock = () => now;
const server = (history: RedemptionRecord[] = []): Api => {
  const api = createMockApi({ clock, onboarded: true });
  return { ...api, samples: undefined, redemption: { ...api.redemption, history: async () => history } };
};
const record = (id: string, appId: string, status: string): RedemptionRecord => ({ id, appId, status, createdAt: now, providerRef: null });

it('기프티콘함은 교환 기록이 없으면 비어 있다', async () => {
  renderApp(<CouponsScreen />, { api: server(), clock });
  await screen.findByText('쓸 수 있는 기프티콘이 없어요');
  expect(screen.queryByTestId('delivery-needsReview')).toBeNull();
});

it('기프티콘함은 서버의 교환 기록을 상태대로 보여 준다', async () => {
  renderApp(<CouponsScreen />, { api: server([record('a', 'hot-latte', 'reserved'), record('b', 'store-voucher', 'succeeded'), record('c', 'iced-americano', 'failed'), record('d', 'ops-only', 'reserved')]), clock });
  await screen.findByTestId('delivery-preparing');
  screen.getByText('보내 드렸어요');
  screen.getByText('확인이 더 필요해요');
  expect(screen.queryByText('쓸 수 있는 기프티콘이 없어요')).toBeNull();
});

it('기프티콘함을 못 읽으면 비었다고 하지 않고 다시 시도하게 한다', async () => {
  const api = server();
  api.redemption.history = () => Promise.reject(new Error('network'));
  renderApp(<CouponsScreen />, { api, clock });
  await screen.findByText('다시 시도', {}, { timeout: 4000 });
  expect(screen.queryByText('쓸 수 있는 기프티콘이 없어요')).toBeNull();
});

it('MY 는 받은 기프티콘 수를 서버 기록으로 센다', async () => {
  renderApp(<MyScreen />, { api: server([record('b', 'store-voucher', 'succeeded'), record('a', 'hot-latte', 'reserved')]), clock });
  await screen.findByLabelText('받은 기프티콘 1개');
  expect(screen.queryByText(/^곧 만료/)).toBeNull();
});

it('충전소는 가짜 미션 대신 준비 중으로 보인다', async () => {
  renderApp(<PointStationScreen />, { api: server(), clock });
  await screen.findByText('충전소를 준비하고 있어요');
});

it('광고가 먹이만 주면 포인트를 준다고 적지 않는다', async () => {
  renderApp(
    <>
      <HomeScreen />
      <BenefitScreen />
    </>,
    { api: server(), clock },
  );
  await screen.findByTestId('snack-ad');
  await screen.findByTestId('offers-soon');
  expect(screen.queryByText(/1~10P/)).toBeNull();
  screen.getByText('광고 보고\n먹이 받기');
  // 출석 1P + 퀴즈 2개
  screen.getByLabelText('더 받을 수 있는 포인트 3P');
});

it('고른 목표 상품을 기기에 적어 두고 다시 열어도 보여 준다', async () => {
  const platform = createMockPlatform({ channel: 'toss' });
  let choose: (id: string) => void = () => undefined;
  const Grab = () => {
    choose = useSampleActions().setGoal;
    return null;
  };
  renderApp(<Grab />, { api: server(), clock, platform });
  choose('hot-latte');
  await waitFor(async () => expect(await platform.storage.getItem('goal-product')).toBe('hot-latte'));
  screen.unmount();
  renderApp(<HomeScreen />, { api: server(), clock, platform });
  await screen.findByTestId('goal-box');
  screen.getByLabelText(/^목표 상품, 카페 라떼까지/);
});
