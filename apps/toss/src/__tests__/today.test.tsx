import React from 'react';
import { fireEvent, screen, waitFor, within } from '@testing-library/react-native';
import { createMockApi } from '@dukbune/api';
import { emptyQuizDay, encodeQuizDay, quizStorageKey } from '@dukbune/core';
import { HomeScreen, PetScreen } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { renderApp } from '../testing/renderApp';

// 금요일 낮 12시 (점심 시간)
const now = new Date(2026, 11, 18, 12);
const clock = () => now;

describe('오늘 할 일 · 미션 상자', () => {
  it('출석하면 상자가 오고, 광고를 보면 열려 먹이만 받는다 (간식 광고 횟수와 따로)', async () => {
    const api = createMockApi({ clock, onboarded: true });
    await api.attendance.checkIn();
    const before = await api.wallet.snapshot();
    renderApp(<HomeScreen />, { api, clock });

    expect(await screen.findByLabelText('오늘 할 일 1/4')).toBeTruthy();
    // 시트로 막지 않고 카드 안에서 알린다
    await screen.findByText('출석 상자가 도착했어요');
    expect(screen.queryByText('오늘 받은 미션 상자')).toBeNull();
    fireEvent.press(await screen.findByTestId('today-unopened'));
    await screen.findByText('오늘 받은 미션 상자');
    fireEvent.press(within(screen.getByTestId('box-attendance')).getByLabelText('광고 보고 열기'));

    await screen.findByText('출석 상자에서 먹이 10개가 나왔어요');
    const after = await api.wallet.snapshot();
    expect(after.food - before.food).toBe(10);
    expect(after.points).toBe(before.points);
    expect((await api.ads.usedToday('toss')).mission_box).toBe(1);
    expect(screen.getByText('더기 간식 받기 0/10')).toBeTruthy();
    expect(screen.getByLabelText('미션 상자 3개 열기 1/3, 아직')).toBeTruthy();
    expect(screen.queryByTestId('today-unopened')).toBeNull();
  });

  it('도착 안내에서 바로 열 수 있고, 열면 안내가 사라진다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    await api.attendance.checkIn();
    renderApp(<HomeScreen />, { api, clock });

    fireEvent.press(await screen.findByTestId('box-arrived-open'));
    await screen.findByText('출석 상자에서 먹이 10개가 나왔어요');
    expect((await api.ads.usedToday('toss')).mission_box).toBe(1);
    await waitFor(() => expect(screen.queryByTestId('box-arrived')).toBeNull());
  });

  it('광고를 낼 수 없으면 도착 안내도 띄우지 않는다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    const platform = createMockPlatform({ channel: 'toss' });
    platform.ads.isAvailable = async () => false;
    await api.attendance.checkIn();
    renderApp(<HomeScreen />, { api, clock, platform });
    await screen.findByLabelText('오늘 할 일 1/3');
    expect(screen.queryByTestId('box-arrived')).toBeNull();
  });

  it('할 일 줄을 누르면 바로 하러 가고, 끝낸 일은 누를 수 없다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    await api.attendance.checkIn();
    const { moves } = renderApp(<HomeScreen />, { api, clock });
    await screen.findByLabelText('오늘 할 일 1/4');
    fireEvent.press(screen.getByTestId('today-task-attend'));
    fireEvent.press(screen.getByTestId('today-task-quiz'));
    fireEvent.press(screen.getByTestId('today-task-meal'));
    expect(moves).toEqual(['push /quiz', 'push /pet']);
  });

  it('4칸을 다 하면 오늘 상자에서 먹이 5개, 하루 한 번', async () => {
    const api = createMockApi({ clock, onboarded: true });
    const platform = createMockPlatform({ channel: 'toss' });
    await api.attendance.checkIn();
    await api.pet.feed(1, 'req-1');
    await platform.storage.setItem(quizStorageKey('daily', now), encodeQuizDay({ ...emptyQuizDay, doneElsewhere: true }));
    for (const id of ['a', 'b', 'c']) await api.ads.claim({ channel: 'toss', placement: 'mission_box', requestId: id });
    const before = (await api.wallet.snapshot()).food;
    renderApp(<HomeScreen />, { api, clock, platform });

    expect(await screen.findByLabelText('오늘 할 일 4/4')).toBeTruthy();
    fireEvent.press(await screen.findByLabelText('오늘 상자 열기'));
    await screen.findByText('먹이 5개를 받았어요. 내일 또 만나요!');
    await screen.findByText('오늘 상자를 열었어요. 내일 또 만나요!');
    expect((await api.wallet.snapshot()).food - before).toBe(5);
    expect(screen.queryByLabelText('오늘 상자 열기')).toBeNull();
    await expect(api.rewards.claimFood('today_box')).rejects.toThrow('limit_reached');
  });

  it('광고를 낼 수 없으면 상자 칸을 빼고 3칸으로 센다', async () => {
    const api = createMockApi({ clock, onboarded: true });
    const platform = createMockPlatform({ channel: 'toss' });
    platform.ads.isAvailable = async () => false;
    await api.attendance.checkIn();
    renderApp(<HomeScreen />, { api, clock, platform });

    expect(await screen.findByLabelText('오늘 할 일 1/3')).toBeTruthy();
    expect(screen.queryByTestId('today-task-boxes')).toBeNull();
    expect(screen.queryByTestId('today-unopened')).toBeNull();
  });
});

describe('펫 오늘 소식', () => {
  it('홈과 펫 방에 펫이 한 줄을 건다 (종 울음소리로 끝난다)', async () => {
    const api = createMockApi({ clock, onboarded: true });
    renderApp(<HomeScreen />, { api, clock });
    // keepAll 이 끼운 보이지 않는 줄바꿈 방지 문자를 뺀다
    const line = ((await screen.findByTestId('pet-news')).props.children as string).replace(/\u2060/g, '');
    expect(line).toMatch(/멍!$/);
    screen.unmount();

    renderApp(<PetScreen />, { api, clock });
    await waitFor(() => expect((screen.getByTestId('pet-news').props.children as string).replace(/\u2060/g, '')).toBe(line));
  });
});
