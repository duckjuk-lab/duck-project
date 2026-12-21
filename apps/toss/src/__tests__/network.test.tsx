import React from 'react';
import { act, fireEvent, screen, waitFor } from '@testing-library/react-native';
import { ApiError, createMockApi, type Api } from '@dukbune/api';
import { createMockPlatform } from '@dukbune/platform';
import { FirstFeedScreen, HomeScreen, InboxScreen, MyScreen, PointsScreen } from '@dukbune/features';
import { renderApp } from '../testing/renderApp';

/** 느리거나 끊긴 네트워크 */
const now = new Date(2026, 11, 18, 12);
const offline = () => Promise.reject(new ApiError('Network request failed', ''));
const member = () => createMockApi({ clock: () => now, onboarded: true });
const retryWait = { timeout: 4000 };

async function withFood(): Promise<Api> {
  const api = member();
  await api.attendance.checkIn();
  return api;
}

function open(ui: React.ReactElement, api: Api, platform = createMockPlatform({ channel: 'toss' }), clock = () => now) {
  return renderApp(ui, { api, clock, platform });
}

describe('불러오지 못했을 때', () => {
  it('홈은 0P 대신 연결 안내를 보여 주고, 다시 시도하면 돌아온다', async () => {
    const api = await withFood();
    const snapshot = api.wallet.snapshot;
    api.wallet.snapshot = offline;
    open(<HomeScreen />, api);
    expect(screen.getByTestId('loading')).toBeTruthy();
    await screen.findByTestId('load-error', {}, retryWait);
    expect(screen.queryByTestId('home-points')).toBeNull();
    api.wallet.snapshot = snapshot;
    fireEvent.press(screen.getByTestId('load-retry'));
    await waitFor(() => expect(screen.getByTestId('home-points')).toHaveTextContent(/오늘 \+1P/));
  });

  it('포인트 내역·알림함도 빈 화면으로 두지 않는다', async () => {
    const api = member();
    api.wallet.snapshot = offline;
    api.inbox.list = offline;
    open(
      <>
        <PointsScreen />
        <InboxScreen />
      </>,
      api,
    );
    await waitFor(() => expect(screen.getAllByTestId('load-error')).toHaveLength(2), retryWait);
    expect(screen.queryByText('새 알림이 없어요')).toBeNull();
  });

  it('MY 는 막지 않고 카드로 알린다. 고객센터는 열 수 있다', async () => {
    const api = member();
    api.wallet.snapshot = offline;
    const { moves } = open(<MyScreen />, api);
    await screen.findByTestId('my-load-error', {}, retryWait);
    expect(screen.getByTestId('my-points')).toHaveTextContent('-');
    fireEvent.press(screen.getByLabelText('고객센터'));
    expect(moves).toEqual(['push /support']);
  });
});

describe('먹이 주기', () => {
  it('보내는 중에 또 눌러도 누른 만큼만 먹인다', async () => {
    const api = await withFood();
    const counts: number[] = [];
    const feed = api.pet.feed;
    let release = () => {};
    const gate = new Promise<void>((r) => (release = r));
    api.pet.feed = async (count, id) => {
      counts.push(count);
      if (counts.length === 1) await gate;
      return feed(count, id);
    };
    open(<HomeScreen />, api);
    fireEvent.press(await screen.findByTestId('feed'));
    await waitFor(() => expect(counts).toEqual([1]), retryWait);
    fireEvent.press(screen.getByTestId('feed'));
    await waitFor(() => expect(counts).toEqual([1, 1]), retryWait);
    await act(async () => release());
    // 요소째 비교하면 실패할 때마다 화면 전체를 글자로 풀어 느리다
    await waitFor(() => expect(!!screen.queryByLabelText('먹이 주기, 먹이 3개 있어요')).toBe(true));
    await waitFor(() => expect(!!screen.queryByText('냠냠!')).toBe(false), retryWait);
    expect((await api.wallet.snapshot()).food).toBe(3);
  });

  it('누르고 바로 화면을 떠나도 먹이를 보낸다', async () => {
    const api = await withFood();
    open(<HomeScreen />, api);
    fireEvent.press(await screen.findByTestId('feed'));
    screen.unmount();
    await waitFor(async () => expect((await api.wallet.snapshot()).food).toBe(4));
  });

  it('연결이 끊기면 같은 요청 번호로 한 번 더 보내고, 그래도 안 되면 알린다', async () => {
    const api = await withFood();
    const ids: string[] = [];
    api.pet.feed = (_count, id) => {
      ids.push(id);
      return offline();
    };
    open(<HomeScreen />, api);
    fireEvent.press(await screen.findByTestId('feed'));
    await screen.findByText('먹이를 주지 못했어요. 잠시 뒤 다시 해 주세요', {}, retryWait);
    expect(ids).toHaveLength(2);
    expect(ids[0]).toBe(ids[1]);
    expect(screen.getByLabelText('먹이 주기, 먹이 5개 있어요')).toBeTruthy();
  });
});

it('광고를 다 봤는데 끊기면, 다시 누를 때 광고 없이 보상을 받는다', async () => {
  const api = member();
  const platform = createMockPlatform({ channel: 'toss' });
  const showRewarded = jest.spyOn(platform.ads, 'showRewarded');
  const claim = api.ads.claim;
  const ids: string[] = [];
  let online = false;
  api.ads.claim = (input) => {
    ids.push(input.requestId);
    return online ? claim(input) : offline();
  };
  let at = now;
  const { moves } = open(<HomeScreen />, api, platform, () => at);
  fireEvent.press(await screen.findByTestId('snack-ad'));
  await screen.findByText('연결이 끊겨 먹이를 아직 못 받았어요. 다시 누르면 광고 없이 받아요', {}, retryWait);
  // 실패한 요청이 화면에서 끝난 뒤에 다시 누른다
  await act(async () => void jest.advanceTimersByTime(50));
  online = true;
  fireEvent.press(screen.getByTestId('snack-ad'));
  await waitFor(() => expect(moves).toEqual(['push /ad-bonus']));
  expect(showRewarded).toHaveBeenCalledTimes(1);
  expect(new Set(ids).size).toBe(1);
  // 받은 뒤에는 다시 광고를 본다 (5분 뒤)
  at = new Date(now.getTime() + 6 * 60_000);
  fireEvent.press(screen.getByTestId('snack-ad'));
  await waitFor(() => expect(showRewarded).toHaveBeenCalledTimes(2));
});

it('첫 펫을 남기지 못하면 다음으로 넘어가지 않고 다시 누르게 한다', async () => {
  const api = createMockApi({ clock: () => now });
  const choose = api.pet.choose;
  api.pet.choose = offline;
  open(<FirstFeedScreen />, api);
  fireEvent.press(screen.getByTestId('first-feed'));
  await screen.findByText('먹이를 주지 못했어요. 다시 눌러 주세요');
  expect(screen.queryByTestId('first-feed-next')).toBeNull();
  api.pet.choose = choose;
  fireEvent.press(screen.getByTestId('first-feed'));
  await screen.findByText('다음');
  expect(await api.pet.current()).toMatchObject({ totalFed: 1 });
});
