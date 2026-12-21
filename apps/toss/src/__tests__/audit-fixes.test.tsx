import React from 'react';
import { fireEvent, screen, waitFor } from '@testing-library/react-native';
import { createMockApi } from '@dukbune/api';
import { AdBonusScreen, BenefitScreen, ExchangeScreen, HomeScreen, PetScreen, PointsScreen, QuizScreen, type SampleState } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { pressAttend } from '../testing/pressAttend';
import { renderApp } from '../testing/renderApp';

const now = new Date(2026, 11, 18, 12);
const clock = () => now;
const closedEarly = () => {
  const platform = createMockPlatform({ channel: 'toss' });
  platform.ads.showRewarded = async () => ({ rewarded: false, reason: 'closed_early' });
  return platform;
};
const needAds = (adsNeeded: number): Partial<SampleState> => ({ productId: 'iced-americano', gate: { gate: 'needAds', adsNeeded } });

describe('포인트 교환', () => {
  it('교환하면 열려 있던 다른 화면의 포인트도 바로 줄어든다', async () => {
    const api = createMockApi({ clock, onboarded: true, opening: { point: 12_480 } });
    renderApp(
      <>
        <PointsScreen />
        <ExchangeScreen />
      </>,
      { api, clock, sample: { productId: 'iced-americano', verified: true } },
    );
    await waitFor(() => expect(screen.getByTestId('points-balance')).toHaveTextContent('12,480P'));
    fireEvent.press(screen.getByTestId('exchange'));
    await screen.findByText(/받을까요\?$/);
    // 확인 시트의 버튼이 화면 아래 고정 버튼보다 앞에 있다
    fireEvent.press(screen.getAllByLabelText('교환하기')[0]!);
    await waitFor(() => expect(screen.getByTestId('points-balance')).toHaveTextContent('7,780P'), { timeout: 3000 });
  });

  it('광고가 모자라면 진짜로 광고를 보여 주고, 본 만큼 줄어든다', async () => {
    const api = createMockApi({ clock, onboarded: true, opening: { point: 12_480 } });
    const { moves } = renderApp(<ExchangeScreen />, { api, clock, sample: needAds(2) });
    fireEvent.press(await screen.findByTestId('need-ads-watch'));
    await waitFor(() => expect(moves).toEqual(['push /ad-bonus']));
    expect((await api.ads.usedToday('toss')).home_mission).toBe(1);
    await screen.findByText('광고 1번 더 보면 교환할 수 있어요');
  });

  it('광고를 중간에 닫으면 보상 화면으로 가지 않는다', async () => {
    const api = createMockApi({ clock, onboarded: true, opening: { point: 12_480 } });
    const { moves } = renderApp(<ExchangeScreen />, { api, clock, platform: closedEarly(), sample: needAds(2) });
    fireEvent.press(await screen.findByTestId('need-ads-watch'));
    await screen.findByText('광고를 끝까지 보면 먹이를 받아요');
    expect(moves).toEqual([]);
  });
});

describe('먹이가 떨어졌을 때', () => {
  it('오늘 할 수 있는 것이 없으면 내일을 안내하고 닫을 수 있다', async () => {
    const api = createMockApi({ clock, onboarded: true, opening: { care: -10 }, adUsed: { home_mission: 10 } });
    await api.attendance.checkIn();
    await api.quiz.submit('daily', 1);
    const platform = createMockPlatform({ channel: 'toss' });
    renderApp(
      <>
        <QuizScreen />
        <PetScreen />
      </>,
      { api, clock, platform },
    );
    // 서버에서 이미 끝난 퀴즈를 기기에도 적는다
    fireEvent.press(await screen.findByTestId('quiz-option-1'));
    await screen.findByText('오늘 퀴즈는 이미 풀었어요');
    fireEvent.press(await screen.findByLabelText('먹이 주기, 먹이 없음'));
    await screen.findByText('내일 출석하면 먹이 5개를 받아요');
    expect(screen.queryByLabelText('광고 보기, 먹이 10개 + 포인트')).toBeNull();
    fireEvent.press(screen.getByTestId('no-food-ok'));
    await waitFor(() => expect(screen.queryByText('먹이가 다 떨어졌어요')).toBeNull());
  });

  it('남은 방법만 말한다', async () => {
    renderApp(<PetScreen />, { api: createMockApi({ clock, onboarded: true, adUsed: { home_mission: 10 } }), clock });
    fireEvent.press(await screen.findByLabelText('먹이 주기, 먹이 없음'));
    await screen.findByText('출석, 퀴즈로 먹이를 모을 수 있어요');
  });
});

describe('다음 광고 안내', () => {
  const show = (sample: Partial<SampleState>, used = 3) => renderApp(<AdBonusScreen />, { api: createMockApi({ clock, onboarded: true, adUsed: { home_mission: used } }), clock, sample });

  it('쉬는 시간이 남았으면 남은 분을 말한다', async () => {
    show({ adNextAt: new Date(now.getTime() + 3 * 60_000) });
    await screen.findByText('다음 광고는 3분 뒤에 볼 수 있어요');
  });

  it('하루 횟수를 다 봤으면 내일을 말한다', async () => {
    show({}, 10);
    await screen.findByText('오늘 광고는 다 봤어요. 내일 또 볼 수 있어요');
  });

  it('쉬는 시간이 없으면 말하지 않는다', async () => {
    show({});
    await screen.findByText('3 / 10');
    expect(screen.queryByTestId('next-ad')).toBeNull();
  });

  it('혜택 탭은 기다리는 동안 알림을 약속하지 않는다', async () => {
    renderApp(<BenefitScreen />, { api: createMockApi({ clock, onboarded: true }), clock, sample: { adNextAt: new Date(now.getTime() + 60_000) } });
    await screen.findByLabelText('1분 0초 뒤에');
    expect(screen.getByTestId('benefit-ad')).toHaveTextContent('1분 0초 뒤에');
  });
});

describe('광고를 중간에 닫았을 때', () => {
  it('연속 지키기는 출석이 아직이라고 알려 준다', async () => {
    let day = 10;
    const moving = () => new Date(2026, 11, day, 12);
    const api = createMockApi({ clock: moving, onboarded: true });
    for (; day <= 14; day++) await api.attendance.checkIn();
    day = 16;
    renderApp(<HomeScreen />, { api, clock: moving, platform: closedEarly() });
    await pressAttend();
    fireEvent.press(await screen.findByText('광고 보고 지키기 · 15초'));
    await screen.findByText('광고를 끝까지 봐야 연속을 지킬 수 있어요. 출석은 아직 안 했어요');
  });

  it('퀴즈 다시 풀기도 이유를 알려 준다', async () => {
    renderApp(<QuizScreen />, { platform: closedEarly() });
    fireEvent.press(await screen.findByTestId('quiz-option-0'));
    fireEvent.press(await screen.findByTestId('quiz-retry'));
    await screen.findByText('광고를 끝까지 봐야 다시 풀 수 있어요');
  });
});
