import React from 'react';
import { fireEvent, screen, waitFor } from '@testing-library/react-native';
import { createMockApi } from '@dukbune/api';
import { emptyQuizDay, encodeQuizDay, quizStorageKey } from '@dukbune/core';
import { HomeScreen, PetScreen } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { renderApp } from '../testing/renderApp';

// 금요일 낮 12시 (점심 시간)
const now = new Date(2026, 11, 18, 12);
const clock = () => now;

describe('오늘 할 일', () => {
  it('홈 카드는 몇 개 했는지 보여 주고, 누르면 펫 탭의 목록으로 간다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    await api.attendance.checkIn();
    const { moves } = renderApp(<HomeScreen />, { api, clock });
    await screen.findByText('오늘 할 일 1/4');
    fireEvent.press(screen.getByTestId('today-card'));
    expect(moves).toEqual(['reset /']);
  });

  it('4개를 다 하면 오늘 상자에서 먹이 5개, 하루 한 번', async () => {
    const api = createMockApi({ clock, onboarded: true });
    const platform = createMockPlatform({ channel: 'toss' });
    await api.attendance.checkIn();
    await api.pet.feed(1, 'req-1');
    await platform.storage.setItem(quizStorageKey('daily', now), encodeQuizDay({ ...emptyQuizDay, doneElsewhere: true }));
    for (const id of ['a', 'b', 'c']) await api.ads.claim({ channel: 'toss', placement: 'mission_box', requestId: id });
    const before = (await api.wallet.snapshot()).food;
    renderApp(<HomeScreen />, { api, clock, platform });

    await screen.findByText('오늘 할 일 4/4');
    fireEvent.press(await screen.findByTestId('open-today-box'));
    await screen.findByText('먹이 5개를 받았어요. 내일 또 만나요!');
    await screen.findByText('오늘 상자를 열었어요. 내일 또 만나요!');
    expect((await api.wallet.snapshot()).food - before).toBe(5);
    expect(screen.queryByTestId('open-today-box')).toBeNull();
    await expect(api.rewards.claimFood('today_box')).rejects.toThrow('limit_reached');
  });

  it('출석하면 상자가 오고, 광고를 보면 열려서 먹이 10개를 받는다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    await api.attendance.checkIn();
    const before = (await api.wallet.snapshot()).food;
    renderApp(<HomeScreen />, { api, clock });
    await screen.findByText('출석 상자가 도착했어요');
    fireEvent.press(screen.getByTestId('open-box'));
    await screen.findByText('출석 상자에서 먹이 10개가 나왔어요');
    await waitFor(() => expect(screen.queryByTestId('unopened-boxes')).toBeNull());
    expect((await api.wallet.snapshot()).food - before).toBe(10);
    // 간식 광고 횟수는 그대로다
    expect(await api.ads.usedToday('toss')).toEqual({ mission_box: 1 });
  });

  it('광고를 중간에 닫으면 상자는 그대로 남는다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    const platform = createMockPlatform({ channel: 'toss' });
    platform.ads.showRewarded = async () => ({ rewarded: false, reason: 'closed_early' });
    await api.attendance.checkIn();
    renderApp(<HomeScreen />, { api, clock, platform });
    fireEvent.press(await screen.findByTestId('open-box'));
    await screen.findByText('광고를 끝까지 보면 먹이를 받아요');
    expect(screen.getByText('출석 상자가 도착했어요')).toBeTruthy();
  });

  it('상자가 여러 개면 목록에서 하나씩 연다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    await api.attendance.checkIn();
    await api.pet.feed(1, 'req-1');
    renderApp(<PetScreen />, { api, clock });
    fireEvent.press(await screen.findByLabelText('열지 않은 상자 2개 보기'));
    fireEvent.press(await screen.findByTestId('open-lunch'));
    await screen.findByText('점심밥 상자에서 먹이 10개가 나왔어요');
    await screen.findByLabelText('열지 않은 상자 1개 보기');
    await screen.findByLabelText('미션 상자 3개 열기, 3개 중 1개');
  });

  it('광고를 낼 수 없으면 상자 칸을 빼고 3개로 센다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    const platform = createMockPlatform({ channel: 'toss' });
    platform.ads.isAvailable = async () => false;
    await api.attendance.checkIn();
    renderApp(<HomeScreen />, { api, clock, platform });
    await screen.findByText('오늘 할 일 1/3');
    expect(screen.queryByTestId('unopened-boxes')).toBeNull();
  });
});

describe('펫 오늘 소식', () => {
  it('홈과 펫 방에 펫이 한 줄을 건다 (종 울음소리로 끝난다)', async () => {
    const api = createMockApi({ clock, onboarded: true });
    renderApp(<HomeScreen />, { api, clock });
    const line = (await screen.findByLabelText(/^콩떡의 오늘 소식: .*멍!$/)).props.accessibilityLabel as string;
    screen.unmount();

    renderApp(<PetScreen />, { api, clock });
    await screen.findByLabelText(line);
  });
});
