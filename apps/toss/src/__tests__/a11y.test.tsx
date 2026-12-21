import React from 'react';
import { AccessibilityInfo } from 'react-native';
import { fireEvent, screen, waitFor } from '@testing-library/react-native';
import { ApiError, createMockApi, type Api } from '@dukbune/api';
import * as features from '@dukbune/features';
import { createMockPlatform } from '@dukbune/platform';
import { renderApp } from '../testing/renderApp';
import { spoken } from '../testing/spoken';

/** 화면 낭독기(VoiceOver·TalkBack)가 읽는 내용 */
const now = new Date(2026, 11, 18, 12);
const { BenefitScreen, HomeScreen, InboxScreen, NoticesScreen, PetScreen, SettingsScreen, TermsScreen } = features;
const read = () => spoken(screen.toJSON() as Parameters<typeof spoken>[0]).map((l) => l.replace(/\n/g, ' '));

async function open(Screen: React.ComponentType, change?: (api: Api) => void, channel: 'toss' | 'app' = 'toss') {
  const api = createMockApi({ clock: () => now, onboarded: true });
  await api.attendance.checkIn();
  change?.(api);
  renderApp(<Screen />, { api, clock: () => now, platform: createMockPlatform({ channel }) });
  // 요소를 그대로 비교하면 실패할 때마다 화면 전체를 글자로 풀어 5초를 넘긴다
  await waitFor(() => expect(!!screen.queryByTestId('loading')).toBe(false), { timeout: 4000 });
  return api;
}

const everyScreen = Object.entries(features).filter(([name]) => name.endsWith('Screen') && name !== 'RootScreen') as [string, React.ComponentType][];

it.each(everyScreen)('%s: 이름 없는 버튼이 없고 제목이 있다', async (_name, Screen) => {
  await open(Screen, undefined, 'app');
  await waitFor(() => {
    const lines = read();
    expect(lines.length).toBeGreaterThan(1);
    expect(lines.filter((l) => l.startsWith('(이름 없음)'))).toEqual([]);
  });
  // 홈은 카드 제목이 제목 구실을 한다
  expect(read().some((l) => l.includes('[header'))).toBe(true);
});

it('보이는 보상·상태를 라벨에도 넣는다', async () => {
  await open(HomeScreen);
  await waitFor(() => expect(read()).toContain('오늘의 퀴즈, 아직 안 풀었어요 [button]'));
  expect(read()).toContain('내 포인트 1포인트, 오늘 1포인트 받았어요 [button]');
  await waitFor(() => expect(read()).toContain('오늘 할 일 4개 중 1개 했어요. 다 하면 오늘 상자에서 먹이 5개 [button]'));
});

it('출석 도장은 한 번에 읽는다', async () => {
  await open(BenefitScreen);
  await waitFor(() => expect(read().some((l) => l.includes('7일 중 1일 출석했어요'))).toBe(true));
});

it('누를 수 없는 줄은 버튼으로 읽지 않는다', async () => {
  await open(SettingsScreen);
  expect(read().find((l) => l.startsWith('앱 버전'))).not.toContain('button');
  screen.unmount();
  // 갈 곳이 없는 알림
  await open(InboxScreen, (api) => {
    api.inbox.list = () => Promise.resolve([{ kind: 'reward', title: '출석 상자가 열렸어요', body: '5P를 받았어요', at: now }]);
  });
  await waitFor(() => expect(read().some((l) => l.startsWith('보상, ') && !l.includes('button'))).toBe(true));
});

it('접힌 항목은 종류와 날짜까지 읽는다', async () => {
  await open(NoticesScreen);
  await waitFor(() => expect(read().some((l) => /, 2026\.\d+\.\d+ \[button not expanded\]$/.test(l))).toBe(true));
});

it('체크박스는 체크 상태를 읽는다', async () => {
  await open(TermsScreen);
  fireEvent.press(screen.getByLabelText('필수, 서비스 이용약관'));
  expect(read()).toContain('필수, 서비스 이용약관 [checkbox checked]');
  expect(read()).toContain('필수, 개인정보 수집과 이용 [checkbox not checked]');
});

describe('아이폰에서 저절로 읽기', () => {
  const said = jest.spyOn(AccessibilityInfo, 'announceForAccessibilityWithOptions').mockImplementation(() => undefined);
  const saidNow = jest.spyOn(AccessibilityInfo, 'announceForAccessibility').mockImplementation(() => undefined);
  const texts = () => [...said.mock.calls, ...saidNow.mock.calls].map(([t]) => t);
  beforeEach(() => {
    said.mockClear();
    saidNow.mockClear();
  });

  it('연결 실패를 알린다', async () => {
    await open(HomeScreen, (api) => {
      api.wallet.snapshot = () => Promise.reject(new ApiError('Network request failed', ''));
    });
    expect(texts()).toContain('잠시 연결이 안 돼요. 인터넷 연결을 확인하고 다시 시도해 주세요');
  });

  it('펫 기분은 화면을 열 때는 읽지 않고 먹이를 주면 읽는다', async () => {
    await open(PetScreen);
    const feed = await screen.findByTestId('feed');
    expect(texts()).toEqual([]);
    fireEvent.press(feed);
    await waitFor(() => expect(texts().length).toBeGreaterThan(0));
  });
});
