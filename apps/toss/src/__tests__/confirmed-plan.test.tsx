import React from 'react';
import { act, fireEvent, screen, waitFor } from '@testing-library/react-native';
import { createMockApi } from '@dukbune/api';
import { BenefitScreen, HomeScreen, MyScreen, NotificationSettingsScreen, PetScreen, PointsScreen, ProductsScreen, RewardOddsScreen } from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { renderApp } from '../testing/renderApp';

/** 확정 기획(docs/product-plan.md)에서 정한 화면이 그대로인지 */
const at = (h: number, m = 0) => new Date(2026, 11, 18, h, m);
const now = at(12);
const clock = () => now;
const member = (seed = {}) => createMockApi({ clock, onboarded: true, ...seed });

describe('홈 (3-2)', () => {
  it('제휴 광고 카드가 없다', async () => {
    renderApp(<HomeScreen />, { api: member(), clock });
    await screen.findByTestId('today-card');
    expect(screen.queryByText('제휴 광고 자리')).toBeNull();
  });

  it.each([
    [at(12), '지금 점심밥 시간'],
    [at(16), '저녁까지 2시간'],
    [at(22), '내일 아침 7시'],
  ])('펫 카드의 밥 시간 배지 %s', async (time, label) => {
    renderApp(<HomeScreen />, { api: createMockApi({ clock: () => time, onboarded: true }), clock: () => time });
    await screen.findByText(label);
  });

  it('미션 하나로 목표가 안 채워지면 몇 %가 모이는지 알려 준다', async () => {
    const api = member({ opening: { point: 0 } });
    await api.attendance.checkIn();
    renderApp(<HomeScreen />, { api, clock, sample: { goalProductId: 'gift-card-10000', participations: [] } });
    await waitFor(() => expect(screen.getByTestId('mascot-bubble').props.accessibilityLabel).toMatch(/하면 목표의 \d+%가 모여요|하나면 목표까지 바로 모여요/));
  });
});

describe('펫 (3-5)', () => {
  it('길게 누르면 손을 뗄 때까지 먹이를 준다', async () => {
    renderApp(<PetScreen />, { api: member({ opening: { care: 30 } }), clock });
    const feed = await screen.findByLabelText('먹이 주기, 30개 남음');
    fireEvent(feed, 'longPress');
    // 누르자마자 1개, 그 뒤로 150ms 마다 1개 (테스트 환경은 원래 가짜 시계다)
    act(() => void jest.advanceTimersByTime(150));
    act(() => void jest.advanceTimersByTime(150));
    fireEvent(screen.getByLabelText('먹이 주기, 27개 남음'), 'pressOut');
    act(() => void jest.advanceTimersByTime(600));
    expect(screen.getByLabelText('먹이 주기, 27개 남음')).toBeTruthy();
  });

  it('놀아주면 애정도가 오르고 하루 5번까지', async () => {
    renderApp(<PetScreen />, { api: member(), clock });
    await screen.findByLabelText('애정도 1레벨 낯가림, 다음 레벨까지 10');
    for (const left of [4, 3, 2, 1]) {
      fireEvent.press(screen.getByTestId('play'));
      await screen.findByLabelText(`놀아주기, 오늘 ${left}번 남았어요`);
    }
    fireEvent.press(screen.getByTestId('play'));
    await screen.findByLabelText('내일 또 놀아요');
    screen.getByLabelText('애정도 1레벨 낯가림, 다음 레벨까지 5');
  });
});

it('쇼핑 적립은 "되면 알려주세요"로 신청한다 (3-3)', async () => {
  const api = member();
  renderApp(<BenefitScreen />, { api, clock });
  fireEvent.press(await screen.findByTestId('waitlist-join'));
  await screen.findByText('알림 신청했어요');
  expect(await api.waitlist.joined('shopping_cashback')).toBe(true);
});

it('혜택 맨 위에 오늘 받은 포인트와 더 받을 수 있는 포인트 (3-3)', async () => {
  renderApp(<BenefitScreen />, { api: member(), clock });
  // 출석 1P + 퀴즈 2개 + 광고 10번(한 번에 약 2P)
  await screen.findByLabelText('더 받을 수 있는 포인트 약 23P');
  screen.getByLabelText('오늘 받은 포인트 0P');
});

it('MY 의 나의 기록 (3-6)', async () => {
  renderApp(<MyScreen />, { api: member({ seedLedger: [{ currency: 'point', delta: 40, source: 'quiz', created_at: at(9).toISOString() }] }), clock });
  await screen.findByLabelText('모은 포인트 40P');
  await screen.findByLabelText('함께한 날 1일');
});

it('포인트 내역의 이번 달 합계 (3-7)', async () => {
  renderApp(<PointsScreen />, { api: member({ seedLedger: [{ currency: 'point', delta: 40, source: 'quiz', created_at: at(9).toISOString() }] }), clock });
  await waitFor(() => expect(screen.getByTestId('points-month')).toHaveTextContent('12월 적립 +40P · 사용 −0P'));
});

it('바꿀 수 있어요: 살 수 있는 상품이 없으면 얼마가 남았는지 (3-8)', async () => {
  renderApp(<ProductsScreen />, { api: member(), clock, sample: { affordableOnly: true } });
  await screen.findByText('아직 바로 바꿀 수 있는 상품이 없어요');
});

it('확률이 바뀌기 전에 확률표에서 미리 알린다 (3-11)', async () => {
  renderApp(<RewardOddsScreen />, { api: member({ rouletteUpcoming: { from: new Date(2026, 11, 20), odds: [{ points: 1, percent: 100 }] } }), clock });
  await screen.findByText('12월 20일부터 확률이 바뀌어요');
  screen.getByText('바뀐 뒤: 1P 100%');
});

it('받은 것을 잃지 않게 하는 알림은 끌 수 없다 (3-12)', async () => {
  renderApp(<NotificationSettingsScreen />, { api: member(), clock, platform: createMockPlatform({ channel: 'app' }) });
  const locked = await screen.findByLabelText(/^포인트 소멸, 항상 켜짐/);
  expect(locked.props.accessibilityRole).toBeUndefined();
  screen.getByLabelText(/^연속 출석 지키기, /);
});
