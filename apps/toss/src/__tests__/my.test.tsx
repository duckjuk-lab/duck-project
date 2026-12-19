import React from 'react';
import { fireEvent, screen, waitFor } from '@testing-library/react-native';
import { createMockApi } from '@dukbune/api';
import { createMockPlatform } from '@dukbune/platform';
import {
  BenefitScreen,
  InboxScreen,
  InquiryScreen,
  MainTabs,
  MyScreen,
  NoticesScreen,
  NotificationSettingsScreen,
  LicensesScreen,
  PointsScreen,
  RootScreen,
  SettingsScreen,
  SupportScreen,
  WithdrawScreen,
} from '@dukbune/features';
import { renderApp } from '../testing/renderApp';

const now = new Date(2026, 11, 18, 12);
const member = () => createMockApi({ clock: () => now, onboarded: true });

describe('하단 탭', () => {
  it('온보딩을 마치면 탭으로 혜택·펫·MY 를 오간다', async () => {
    const api = member();
    await api.pet.choose('dog');
    renderApp(<RootScreen />, { api });
    await screen.findByTestId('home');
    fireEvent.press(screen.getByTestId('tab-benefit'));
    await screen.findByTestId('benefit');
    fireEvent.press(screen.getByTestId('tab-my'));
    await screen.findByTestId('my');
    fireEvent.press(screen.getByTestId('tab-pet'));
    await screen.findByTestId('pet');
  });

  it('홈 펫 카드는 탭 안에서는 펫 탭으로 바꾼다', async () => {
    const { moves } = renderApp(<RootScreen />, { api: member() });
    fireEvent.press(await screen.findByTestId('home-pet'));
    await screen.findByTestId('pet');
    expect(moves).toEqual([]);
  });
});

describe('혜택', () => {
  it('혜택 탭에서도 출석하고, 광고 횟수는 홈과 함께 센다', async () => {
    const api = member();
    await api.ads.claim({ channel: 'toss', placement: 'home_mission', requestId: 'a' });
    const { moves } = renderApp(<BenefitScreen />, { api });
    await screen.findByLabelText('광고 보고 먹이 10개, 오늘 10번 중 1번 봤어요');
    await waitFor(() => expect(screen.getByLabelText('출석하기')).toBeEnabled());
    fireEvent.press(screen.getByLabelText('출석하기'));
    await waitFor(() => expect(moves).toEqual(['push /attendance']));
  });
});

describe('포인트 내역', () => {
  it('서버 원장을 날짜별로 보여 주고 사용 칩은 비어 있다', async () => {
    const api = member();
    await api.attendance.checkIn();
    renderApp(<PointsScreen />, { api });
    await screen.findByText('12월 18일 오늘');
    expect(screen.getByTestId('points-balance')).toHaveTextContent('1P');
    expect(screen.getByLabelText('출석 +1P, 오후 12:00')).toBeTruthy();
    fireEvent.press(screen.getByLabelText('사용'));
    await screen.findByText('아직 쓴 포인트가 없어요');
  });
});

describe('곧 사라질 포인트', () => {
  it('1년이 다 되어 가는 포인트가 있으면 맨 위에 알린다', async () => {
    const day = 24 * 60 * 60 * 1000;
    const api = createMockApi({
      clock: () => now,
      onboarded: true,
      seedLedger: [{ currency: 'point', delta: 320, source: 'mission', created_at: new Date(now.getTime() - 340 * day).toISOString() }],
    });
    renderApp(<PointsScreen />, { api });
    await screen.findByTestId('points-expiring');
    expect(screen.getByText(/^320P가 \d+월 \d+일부터 사라져요$/)).toBeTruthy();
  });

  it('없으면 알리지 않는다', async () => {
    const api = member();
    await api.attendance.checkIn();
    renderApp(<PointsScreen />, { api });
    await screen.findByTestId('points-balance');
    expect(screen.queryByTestId('points-expiring')).toBeNull();
  });
});

describe('알림함', () => {
  it('알림을 누르면 적힌 화면으로 가고, 탭으로 거른다', async () => {
    const { moves } = renderApp(<InboxScreen />, { api: member() });
    fireEvent.press(await screen.findByText('콩떡이가 배고파요'));
    expect(moves).toEqual(['push /pet']);
    fireEvent.press(screen.getByLabelText('공지'));
    expect(screen.queryByText('콩떡이가 배고파요')).toBeNull();
    expect(screen.getByText('덕분에를 시작했어요')).toBeTruthy();
  });
});

describe('플로팅 탭바', () => {
  it('토스에서는 탭바를 띄운(플로팅) 형태로, 단독 앱은 아래에 붙여 그린다', async () => {
    renderApp(<MainTabs screens={{ home: () => null, benefit: () => null, pet: () => null, my: () => null }} />);
    expect(await screen.findByTestId('tabbar-floating')).toBeTruthy();
  });
  it('단독 앱은 붙은 탭바', async () => {
    renderApp(<MainTabs screens={{ home: () => null, benefit: () => null, pet: () => null, my: () => null }} />, { platform: createMockPlatform({ channel: 'app' }) });
    expect(await screen.findByTestId('tab-home')).toBeTruthy();
    expect(screen.queryByTestId('tabbar-floating')).toBeNull();
  });
});

describe('뒤로 버튼', () => {
  it('토스에서는 토스 내비 바의 뒤로가기만 쓰고 화면 자체 뒤로 버튼을 숨긴다', async () => {
    renderApp(<SettingsScreen />, { api: member() });
    await screen.findByText('설정');
    expect(screen.queryByLabelText('뒤로')).toBeNull();
  });
  it('단독 앱에서는 화면 뒤로 버튼을 그린다', async () => {
    renderApp(<SettingsScreen />, { api: member(), platform: createMockPlatform({ channel: 'app' }) });
    await screen.findByText('설정');
    expect(screen.getByLabelText('뒤로')).toBeTruthy();
  });
});

describe('MY·설정', () => {
  it('MY 는 포인트와 함께한 날을 보여 주고 설정으로 간다', async () => {
    const api = member();
    await api.pet.choose('cat');
    await api.attendance.checkIn();
    const { moves } = renderApp(<MyScreen />, { api });
    await screen.findByText('인절미와 함께한 지 1일');
    await screen.findByText('지금까지 모은 포인트 1P');
    expect(screen.getByText('고양이 1단계 · 토스로 시작했어요')).toBeTruthy();
    fireEvent.press(screen.getByLabelText('설정'));
    fireEvent.press(screen.getByTestId('my-support'));
    expect(moves).toEqual(['push /settings', 'push /support']);
  });

  it('토스 로그인이라 로그아웃은 없다', async () => {
    renderApp(<SettingsScreen />, { api: member() });
    await screen.findByText('탈퇴하기');
    expect(screen.queryByText('로그아웃')).toBeNull();
  });

  it('앱 버전과 오픈소스 라이선스가 있다. 토스에서는 알림 설정이 없다', async () => {
    const { moves } = renderApp(<SettingsScreen />, { api: member(), platform: createMockPlatform({ channel: 'toss', appVersion: '0.1.0' }) });
    expect(await screen.findByLabelText('앱 버전, 0.1.0')).toBeTruthy();
    expect(screen.queryByTestId('settings-notifications')).toBeNull();
    fireEvent.press(screen.getByText('오픈소스 라이선스'));
    expect(moves).toEqual(['push /licenses']);
  });

  it('라이선스는 채널에 들어간 라이브러리만 보인다', async () => {
    renderApp(<LicensesScreen />, { platform: createMockPlatform({ channel: 'app' }) });
    await screen.findByText('React Native');
    expect(screen.queryByText('Apps in Toss Framework')).toBeNull();
  });

  it('단독 앱은 알림 설정이 있고, 끌 수 없는 알림은 항상 켜짐이다', async () => {
    const platform = createMockPlatform({ channel: 'app' });
    const { moves } = renderApp(<SettingsScreen />, { api: member(), platform });
    fireEvent.press(await screen.findByTestId('settings-notifications'));
    expect(moves).toEqual(['push /notification-settings']);
  });

  it('알림을 끄면 기기에 남는다', async () => {
    const platform = createMockPlatform({ channel: 'app' });
    renderApp(<NotificationSettingsScreen />, { platform });
    expect((await screen.findAllByText('항상 켜짐')).length).toBe(3);
    fireEvent(await screen.findByTestId('push-mealBreakfast'), 'valueChange', false);
    await waitFor(async () => expect(JSON.parse((await platform.storage.getItem('pushPrefs')) ?? '[]')).not.toContain('mealBreakfast'));
    expect(JSON.parse((await platform.storage.getItem('pushPrefs')) ?? '[]')).toContain('giftArrived');
  });

  it('탈퇴는 확인을 거쳐 서버에서 지우고 처음 화면으로 간다', async () => {
    const api = member();
    await api.attendance.checkIn();
    const { moves } = renderApp(<WithdrawScreen />, { api });
    await screen.findByText('· 포인트 1P');
    expect(screen.queryByText(/기프티콘/)).toBeNull();
    fireEvent.press(screen.getByText('광고가 너무 많아요'));
    fireEvent.press(screen.getByTestId('withdraw-understood'));
    fireEvent.press(screen.getByTestId('withdraw-next'));
    fireEvent.press(await screen.findByTestId('withdraw-confirm'));
    await waitFor(() => expect(moves).toEqual(['reset /']));
    expect(await api.consents.hasRequired()).toBe(false);
  });
});

describe('공지·고객센터', () => {
  it('공지는 종류로 거르고 눌러서 펼친다', async () => {
    renderApp(<NoticesScreen />, { api: member() });
    fireEvent.press(await screen.findByLabelText('오늘의 퀴즈가 열렸어요'));
    expect(screen.getAllByLabelText('하루 한 문제, 맞히면 1P와 먹이 5개를 받아요.').length).toBeGreaterThan(0);
    fireEvent.press(screen.getByLabelText('이벤트'));
    await screen.findByText('아직 이벤트 공지가 없어요');
  });

  it('미니앱에서는 교환·충전소 질문을 숨긴다', async () => {
    renderApp(<SupportScreen />, { api: member() });
    await screen.findByLabelText('펫을 다 키우면 어떻게 돼요?');
    await waitFor(() => expect(screen.queryByLabelText('기프티콘은 언제 와요?')).toBeNull());
    expect(screen.queryByLabelText('충전소 미션을 했는데 포인트가 안 들어와요')).toBeNull();
  });

  it('카카오톡 채널은 단독 앱에만 보인다', async () => {
    renderApp(<SupportScreen />, { api: member() });
    await screen.findByTestId('support-inquiry');
    expect(screen.queryByTestId('support-kakao')).toBeNull();
  });

  it('단독 앱에서 카카오톡 채널을 누르면 곧 연다고 알린다', async () => {
    renderApp(<SupportScreen />, { api: member(), platform: createMockPlatform({ channel: 'app' }) });
    fireEvent.press(await screen.findByTestId('support-kakao'));
    await screen.findByText('카카오톡 채널은 곧 열어요. 지금은 1:1 문의를 이용해 주세요');
  });

  it('1:1 문의는 5자 이상이어야 보내진다', async () => {
    renderApp(<InquiryScreen />, { api: member() });
    fireEvent.changeText(screen.getByTestId('inquiry-body'), '짧아');
    fireEvent.press(screen.getByTestId('inquiry-send'));
    expect(screen.queryByText('문의를 보냈어요')).toBeNull();
    fireEvent.press(screen.getByLabelText('계정'));
    fireEvent.changeText(screen.getByTestId('inquiry-body'), '탈퇴 전에 포인트를 어떻게 쓰나요?');
    fireEvent.press(screen.getByTestId('inquiry-send'));
    await screen.findByText('문의를 보냈어요');
  });
});
