import React from 'react';
import { act, fireEvent, screen, waitFor } from '@testing-library/react-native';
import { createMockApi, type Api } from '@dukbune/api';
import { createMockPlatform } from '@dukbune/platform';
import { FirstFeedScreen, FirstPointScreen, GuardianScreen, HomeScreen, PetPickScreen, RootScreen, useOnboarding } from '@dukbune/features';
import { pressAttend } from '../testing/pressAttend';
import { renderApp } from '../testing/renderApp';

const now = new Date(2026, 11, 18, 12);

function setup(ui: React.ReactElement, api: Api = createMockApi({ clock: () => now })) {
  return renderApp(ui, { api, clock: () => now });
}

beforeEach(() => act(() => useOnboarding.getState().reset()));

describe('온보딩', () => {
  it('처음 온 사람은 약관부터 본다. 필수 동의와 출생연도가 있어야 다음으로 간다', async () => {
    const { moves } = setup(<RootScreen />);
    fireEvent.press(await screen.findByTestId('terms-next'));
    expect(moves).toEqual([]);

    // 모두 동의는 선택까지 켠다
    fireEvent.press(screen.getByTestId('terms-all'));
    expect(useOnboarding.getState().agreed.has('benefitPush')).toBe(true);
    // 다음을 누르면 출생연도를 한 번 묻는다
    fireEvent.press(screen.getByTestId('terms-next'));
    expect(moves).toEqual([]);
    fireEvent.press(await screen.findByLabelText('2000년생'));
    expect(moves).toEqual(['push /onboarding/guardian']);
  });

  it('약관 옆 보기를 누르면 그 약관 전문으로 간다 (동의는 그대로)', async () => {
    const { moves } = setup(<RootScreen />);
    fireEvent.press(await screen.findByLabelText('서비스 이용약관 보기'));
    expect(moves).toEqual(['push /terms/detail']);
    expect(screen.queryByLabelText('만 14세 이상이에요 보기')).toBeNull();
  });

  it('만 14세 미만일 수 있는 해를 고르면 안내하고 막는다', async () => {
    const { moves } = setup(<RootScreen />);
    fireEvent.press(await screen.findByTestId('terms-all'));
    fireEvent.press(screen.getByTestId('terms-next'));
    fireEvent.press(await screen.findByLabelText('2012년생'));
    await screen.findByText('아직 가입할 수 없는 나이예요');
    // 나이 항목을 손으로 다시 켜도 넘어가지 않고 출생연도를 다시 묻는다
    fireEvent.press(screen.getByTestId('terms-age'));
    fireEvent.press(screen.getByTestId('terms-next'));
    await screen.findByLabelText('2000년생');
    expect(moves).toEqual([]);
  });

  it('반려동물을 고르면 다음으로 간다', () => {
    const { moves } = setup(<GuardianScreen />);
    fireEvent.press(screen.getByLabelText('강아지랑 살아요'));
    fireEvent.press(screen.getByTestId('guardian-next'));
    expect(moves).toEqual(['push /onboarding/pet-pick']);
  });

  it('펫을 고르고 첫 먹이를 주면 서버에 펫이 생긴다', async () => {
    const { moves, api } = setup(
      <>
        <PetPickScreen />
        <FirstFeedScreen />
      </>,
    );
    fireEvent.press(screen.getByLabelText('오리'));
    fireEvent.press(screen.getByTestId('pet-pick-next'));
    expect(screen.getByText('두부에게\n첫 먹이를 줘 볼까요?')).toBeTruthy();
    fireEvent.press(screen.getByTestId('first-feed'));
    await screen.findByText('냠냠! 고마워요 꽥!');
    await waitFor(async () => expect(await api.pet.current()).toMatchObject({ species: 'duck', totalFed: 1 }));
    fireEvent.press(screen.getByTestId('first-feed-next'));
    expect(moves).toEqual(['push /onboarding/first-feed', 'push /onboarding/first-point']);
  });

  it('시작하기를 누르면 약관 동의를 남기고 첫 출석을 한 뒤, 토스에서는 알림을 묻지 않고 처음 화면으로 간다', async () => {
    act(() => {
      useOnboarding.getState().toggleAllTerms();
      useOnboarding.getState().setBirthYear(2000, now);
    });
    const { moves, api } = setup(<FirstPointScreen />);
    fireEvent.press(screen.getByTestId('first-point-start'));
    await waitFor(() => expect(moves).toEqual(['reset /']));
    expect(await api.consents.hasRequired()).toBe(true);
    expect((await api.attendance.status()).streak).toBe(1);
    expect((await api.wallet.snapshot()).points).toBe(1);
  });

  it('첫 출석이 실패해도 가입은 마친다', async () => {
    act(() => {
      useOnboarding.getState().toggleAllTerms();
      useOnboarding.getState().setBirthYear(2000, now);
    });
    const api = createMockApi({ clock: () => now });
    api.attendance.checkIn = () => Promise.reject(new Error('offline'));
    const { moves } = setup(<FirstPointScreen />, api);
    fireEvent.press(screen.getByTestId('first-point-start'));
    await waitFor(() => expect(moves).toEqual(['reset /']));
    expect(await api.consents.hasRequired()).toBe(true);
  });
});

describe('홈', () => {
  it('온보딩을 마친 회원은 홈을 본다. 출석하면 포인트가 오른다', async () => {
    setup(<RootScreen />, createMockApi({ clock: () => now, onboarded: true }));
    await screen.findByTestId('home');
    await screen.findByLabelText('더기: 출석하면 먹이 5개, 오늘도 와 줘서 고마워요');
    await pressAttend();
    await screen.findByText('1일째 출석했어요');
    await waitFor(() => expect(screen.getByTestId('home-points')).toHaveTextContent(/1P오늘 \+1P/));
  });

  it('광고를 보면 간식 횟수가 오르고, 먹이를 줄 수 있다', async () => {
    const api = createMockApi({ clock: () => now, onboarded: true });
    const { moves } = setup(<HomeScreen />, api);
    await screen.findByText('더기 간식 받기 0/10');
    fireEvent.press(await screen.findByTestId('snack-ad'));
    await screen.findByText('더기 간식 받기 1/10');
    await waitFor(() => expect(moves).toEqual(['push /ad-bonus']));
    await screen.findByLabelText('먹이 주기, 먹이 10개 있어요');
    fireEvent.press(screen.getByTestId('feed'));
    expect(screen.getByText('냠냠!')).toBeTruthy();
    await waitFor(async () => expect((await api.pet.current())?.totalFed).toBe(2), { timeout: 2000 });
  });

  it('먹이가 없으면 모으는 방법을 알려 준다', async () => {
    setup(<HomeScreen />, createMockApi({ clock: () => now, onboarded: true }));
    await screen.findByTestId('home');
    await screen.findByLabelText('먹이 주기, 먹이가 없어요');
    await screen.findByTestId('snack-ad');
    fireEvent.press(screen.getByTestId('feed'));
    await screen.findByText('먹이가 다 떨어졌어요');
    expect(screen.getByLabelText('출석체크, 먹이 5개')).toBeTruthy();
    // 광고는 혜택 탭에서만 권한다 (확정안 #9)
    expect(screen.queryByLabelText('광고 보기, 먹이 10개 + 포인트')).toBeNull();
  });

  it('광고를 낼 수 없으면(토스 에러 1005) 광고 버튼과 광고 안내를 숨긴다', async () => {
    const platform = createMockPlatform({ channel: 'toss' });
    platform.ads.isAvailable = async () => false;
    renderApp(<HomeScreen />, { api: createMockApi({ clock: () => now, onboarded: true }), clock: () => now, platform });
    await screen.findByTestId('home');
    await screen.findByLabelText('먹이 주기, 먹이가 없어요');
    expect(screen.queryByTestId('snack-ad')).toBeNull();
    fireEvent.press(screen.getByTestId('feed'));
    await screen.findByText('먹이가 다 떨어졌어요');
    expect(screen.queryByLabelText('광고 보기, 먹이 10개 + 포인트')).toBeNull();
  });

  it('토스에서는 걸음 수 미션을 숨긴다', async () => {
    setup(<HomeScreen />, createMockApi({ clock: () => now, onboarded: true }));
    await screen.findByTestId('home');
    expect(screen.queryByText('걸음 수')).toBeNull();
  });
});
