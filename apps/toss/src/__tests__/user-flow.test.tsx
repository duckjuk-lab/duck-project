import React from 'react';
import { Keyboard } from 'react-native';
import { act, fireEvent, screen, waitFor } from '@testing-library/react-native';
import { createMockApi } from '@dukbune/api';
import { AdBonusScreen, BenefitScreen, HomeScreen, InquiryScreen, MyScreen, PetScreen, RootScreen, type SampleState } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { renderApp } from '../testing/renderApp';

const now = new Date(2026, 11, 18, 12);
const clock = () => now;
const member = (seed = {}) => createMockApi({ clock, onboarded: true, ...seed });

describe('할 일을 누르면 바로 하러 간다', () => {
  it('오늘 할 일의 출석·퀴즈·미션 상자', async () => {
    const { moves } = renderApp(<PetScreen />, { api: member(), clock });
    fireEvent.press(await screen.findByLabelText('오늘의 퀴즈 풀기, 아직'));
    expect(moves).toEqual(['push /quiz']);
    // 아직 받은 상자가 없으면 어떻게 받는지 알려 준다
    fireEvent.press(await screen.findByLabelText('미션 상자 3개 열기, 3개 중 0개'));
    await screen.findByText('출석·밥 시간·퀴즈를 하면 상자가 와요');
    fireEvent.press(screen.getByLabelText('출석하기, 아직'));
    await waitFor(() => expect(moves).toContain('push /attendance'));
  });

  it('마친 일은 버튼이 아니다', async () => {
    const api = member();
    await api.attendance.checkIn();
    const { moves } = renderApp(<PetScreen />, { api, clock });
    const done = await screen.findByLabelText('출석하기, 완료');
    fireEvent.press(done);
    expect(moves).toEqual([]);
    expect(done.props.accessibilityRole).toBeUndefined();
  });

  it('홈의 오늘 할 일 카드는 펫 탭을 연다', async () => {
    renderApp(<RootScreen />, { api: member(), clock });
    fireEvent.press(await screen.findByTestId('today-card'));
    await screen.findByLabelText('출석하기, 아직');
  });

  it('출석한 뒤 혜택 탭의 출석 카드를 누르면 출석 결과를 본다', async () => {
    const api = member();
    await api.attendance.checkIn();
    const { moves } = renderApp(<BenefitScreen />, { api, clock });
    fireEvent.press(await screen.findByLabelText('출석체크, 매일 1P, 7일째엔 5P 상자, 7일 중 1일 출석했어요'));
    expect(moves).toEqual(['push /attendance']);
  });
});

describe('아직 못 쓰는 기능은 눌러 보기 전에 알 수 있다', () => {
  it('토스에서는 걸음 보상 버튼이 없고, 꾸미기는 준비 중이라고 적는다', async () => {
    renderApp(<PetScreen />, { api: member(), clock });
    await screen.findByLabelText('꾸미기');
    expect(screen.queryByLabelText('걸음 보상')).toBeNull();
    expect(screen.getByText('준비 중')).toBeTruthy();
  });

  it('걸음을 읽을 수 있는 앱에는 걸음 보상 버튼이 있다', async () => {
    renderApp(<PetScreen />, { api: member(), clock, platform: createMockPlatform({ channel: 'app' }) });
    await screen.findByLabelText('걸음 보상');
  });

  it('MY 의 반려동물 등록', async () => {
    renderApp(<MyScreen />, { api: member(), clock });
    expect((await screen.findByLabelText('함께 사는 반려동물 등록하고 맞춤 상품 받기, 준비 중')).props.accessibilityRole).toBeUndefined();
  });
});

describe('광고 보상', () => {
  const show = (sample: Partial<SampleState>) => renderApp(<AdBonusScreen />, { api: member(), clock, sample });

  it('먹이만 받았으면 +0P 대신 먹이를 보여 주고 포인트 확률은 숨긴다', async () => {
    show({ lastAdBonus: 0 });
    await waitFor(() => expect(screen.getByTestId('ad-bonus-points')).toHaveTextContent('먹이 +10'), { timeout: 3000 });
    expect(screen.queryByText('보너스 확률')).toBeNull();
  });

  it('포인트를 받았으면 포인트와 확률을 보여 준다', async () => {
    show({ lastAdBonus: 5 });
    await waitFor(() => expect(screen.getByTestId('ad-bonus-points')).toHaveTextContent('+5P'), { timeout: 3000 });
    expect(screen.getByText('보너스 확률')).toBeTruthy();
  });
});

it('목표 상품은 이름과 남은 포인트를 줄이지 않고 적는다', async () => {
  renderApp(<HomeScreen />, { api: member({ opening: { point: 6000 } }), clock, sample: { goalProductId: 'gift-card-10000' } });
  await screen.findByText('4,000P 남았어요');
});

it('문의를 쓸 때 키보드가 올라온 만큼 보내기 버튼도 올라간다', async () => {
  type Listener = Parameters<typeof Keyboard.addListener>[1];
  const listeners: Record<string, Listener> = {};
  jest.spyOn(Keyboard, 'scheduleLayoutAnimation').mockImplementation(() => undefined);
  jest.spyOn(Keyboard, 'addListener').mockImplementation((name, fn) => {
    listeners[name] = fn;
    return { remove: () => undefined } as ReturnType<typeof Keyboard.addListener>;
  });
  renderApp(<InquiryScreen />, { api: member(), clock });
  const event = { endCoordinates: { height: 300, screenX: 0, screenY: 500, width: 390 } } as Parameters<Listener>[0];
  act(() => listeners.keyboardWillShow!(event));
  expect(screen.getByTestId('keyboard-space')).toHaveStyle({ height: 300 });
  jest.restoreAllMocks();
});
