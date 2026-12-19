import React from 'react';
import { act, fireEvent, screen, waitFor } from '@testing-library/react-native';
import { createMockApi } from '@dukbune/api';
import { AttendanceRewardScreen, HomeScreen, PetScreen, QuizScreen } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { pressAttend } from '../testing/pressAttend';
import { renderApp } from '../testing/renderApp';

const now = new Date(2026, 11, 18, 12);

describe('오늘의 퀴즈', () => {
  it('틀리면 광고 보고 다시 풀 수 있고, 맞히면 1P와 먹이를 받는다', async () => {
    const { api } = renderApp(<QuizScreen />);
    fireEvent.press(await screen.findByTestId('quiz-option-0'));
    await screen.findByText('아쉽게 틀렸어요');
    fireEvent.press(screen.getByTestId('quiz-retry'));
    await waitFor(() => expect(screen.queryByText('아쉽게 틀렸어요')).toBeNull());
    fireEvent.press(screen.getByTestId('quiz-option-1'));
    await screen.findByText('정답이에요, 1P와 먹이 5개!');
    expect(screen.getByText('한국은행 금융통화위원회가 1년에 8번 기준금리를 정해요.')).toBeTruthy();
    expect((await api.wallet.snapshot()).points).toBe(1);
  });

  it('정답 보기를 누르면 정답과 풀이를 보여 주고 끝난다', async () => {
    const { moves } = renderApp(<QuizScreen />);
    fireEvent.press(await screen.findByTestId('quiz-option-2'));
    fireEvent.press(await screen.findByText('정답 볼게요'));
    await screen.findByText('정답은 2번 한국은행');
    fireEvent.press(screen.getByTestId('quiz-close'));
    expect(moves).toEqual(['back']);
  });

  it('맞히면 광고 보너스(먹이)를 한 번 권하고, 받으면 버튼이 사라진다', async () => {
    const { api } = renderApp(<QuizScreen />);
    fireEvent.press(await screen.findByTestId('quiz-option-1'));
    fireEvent.press(await screen.findByTestId('quiz-bonus'));
    await screen.findByText('먹이 10개를 더 받았어요');
    expect((await api.wallet.snapshot()).food).toBe(15);
    expect((await api.wallet.snapshot()).points).toBe(1);
    await screen.findByTestId('quiz-close');
    expect(screen.queryByTestId('quiz-bonus')).toBeNull();
  });

  it('광고를 낼 수 없으면 보너스를 권하지 않는다', async () => {
    const platform = createMockPlatform({ channel: 'toss' });
    platform.ads.isAvailable = async () => false;
    renderApp(<QuizScreen />, { platform });
    fireEvent.press(await screen.findByTestId('quiz-option-1'));
    await screen.findByTestId('quiz-close');
    expect(screen.queryByTestId('quiz-bonus')).toBeNull();
  });

  it('정답을 본 뒤 유익했어요를 한 번 남긴다', async () => {
    renderApp(<QuizScreen />);
    fireEvent.press(await screen.findByTestId('quiz-option-1'));
    fireEvent.press(await screen.findByTestId('quiz-helpful'));
    await screen.findByText('유익했다고 남겼어요');
  });

  it('서버에서 이미 끝난 날이면 기기 기록이 없어도 끝났다고 보여 준다', async () => {
    const api = createMockApi({ clock: () => now });
    await api.quiz.submit('daily', 1);
    renderApp(<QuizScreen />, { api });
    fireEvent.press(await screen.findByTestId('quiz-option-1'));
    await screen.findByText('오늘 퀴즈는 이미 풀었어요');
  });
});

describe('출석', () => {
  it('홈에서 출석하면 서버가 주고 보상 화면으로 간다', async () => {
    const { moves, api } = renderApp(<HomeScreen />, { api: createMockApi({ clock: () => now, onboarded: true }) });
    await pressAttend();
    await waitFor(() => expect(moves).toEqual(['push /attendance']));
    expect((await api.attendance.status()).streak).toBe(1);
  });

  it('보상 화면은 서버가 준 출석 결과를 보여 준다', async () => {
    const api = createMockApi({ clock: () => now, onboarded: true });
    await api.attendance.checkIn();
    renderApp(<AttendanceRewardScreen />, { api });
    await screen.findByText('1일째 출석했어요');
    expect(screen.getByTestId('attendance-points')).toHaveTextContent('1P 받았어요');
    expect(screen.getByText('엿새만 더 오면 선물 상자를 열 수 있어요')).toBeTruthy();
  });

  it('어제 쉬어서 끊긴 연속은 광고를 보고 지킬 수 있다', async () => {
    let day = 10;
    const clock = () => new Date(2026, 11, day, 12);
    const api = createMockApi({ clock, onboarded: true });
    for (; day <= 14; day++) await api.attendance.checkIn();
    day = 16; // 15일 하루 쉼
    const { moves } = renderApp(<HomeScreen />, { api, clock });
    await pressAttend();
    await screen.findByText('어제 쉬었어요.\n5일 연속을 지킬까요?');
    fireEvent.press(screen.getByText('광고 보고 지키기'));
    await waitFor(() => expect(moves).toEqual(['push /attendance']));
    expect((await api.attendance.status()).streak).toBe(6);
  });

  it('광고를 끝까지 보지 않으면 지키지도 출석하지도 않는다', async () => {
    let day = 10;
    const clock = () => new Date(2026, 11, day, 12);
    const api = createMockApi({ clock, onboarded: true });
    for (; day <= 14; day++) await api.attendance.checkIn();
    day = 16;
    const platform = createMockPlatform({ channel: 'toss' });
    platform.ads.showRewarded = async () => ({ rewarded: false, reason: 'closed_early' });
    const { moves } = renderApp(<HomeScreen />, { api, clock, platform });
    await pressAttend();
    fireEvent.press(await screen.findByText('광고 보고 지키기'));
    await act(async () => {});
    expect(moves).toEqual([]);
    expect((await api.attendance.status()).streak).toBe(5);
  });
});

describe('펫 방', () => {
  it('놀아주기는 서버가 하루 횟수를 센다', async () => {
    renderApp(<PetScreen />, { api: createMockApi({ clock: () => now, onboarded: true }) });
    fireEvent.press(await screen.findByLabelText('놀아주기 5/5'));
    await screen.findByLabelText('놀아주기 4/5');
    expect(screen.getByText('콩떡이 좋아해요 · 애정도 +1')).toBeTruthy();
  });

  it('먹이가 없으면 먹이를 모을 수 있는 곳으로 보낸다', async () => {
    const { moves } = renderApp(<PetScreen />, { api: createMockApi({ clock: () => now, onboarded: true }) });
    fireEvent.press(await screen.findByTestId('pet-gather'));
    expect(screen.queryByTestId('pet-feed')).toBeNull();
    expect(moves).toEqual(['reset /']);
  });

  it('먹이를 주면 끼니와 오늘 먹인 양이 바뀐다', async () => {
    const api = createMockApi({ clock: () => now, onboarded: true });
    await api.ads.claim({ channel: 'toss', placement: 'home_mission', requestId: 'a' });
    renderApp(<PetScreen />, { api });
    await screen.findByLabelText('먹이 주기, 10개 남음');
    expect(screen.getByLabelText('점심밥 지금 밥 시간')).toBeTruthy();
    fireEvent.press(screen.getByTestId('pet-feed'));
    expect(screen.getByLabelText('점심밥 먹었어요')).toBeTruthy();
    await waitFor(async () => expect((await api.pet.current())?.totalFed).toBe(2), { timeout: 2000 });
  });

  it('홈 펫 카드와 퀴즈 줄은 각 화면으로 간다', async () => {
    const { moves } = renderApp(<HomeScreen />, { api: createMockApi({ clock: () => now, onboarded: true }) });
    fireEvent.press(await screen.findByTestId('home-pet'));
    fireEvent.press(screen.getByTestId('today-task-quiz'));
    expect(moves).toEqual(['push /pet', 'push /quiz']);
  });
});
