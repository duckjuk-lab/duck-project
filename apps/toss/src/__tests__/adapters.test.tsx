import React from 'react';
import { Text } from 'react-native';
import { fireEvent, render, screen, waitFor } from '@testing-library/react-native';
import type { ApiClient } from '@dukbune/api';
import { createMockPlatform, PlatformProvider } from '@dukbune/platform';
import { adGroupResolver, createTossAds, type TossAdSdk } from '../adapters/ads';
import { createTossAuth, TossLoginError } from '../adapters/auth';
import { createTossHaptics } from '../adapters/haptics';
import { createTossShare } from '../adapters/share';
import { createTossStorage } from '../adapters/storage';
import { TossSessionGate } from '../session';

type ShowEvent = Parameters<Parameters<TossAdSdk['show']>[0]['onEvent']>[0];

function fakeSdk(opts: { load?: 'loaded' | 'error' | 'blocked' | 'never'; show?: ShowEvent['type'][]; supported?: boolean }): TossAdSdk & { shown: string[]; loads: string[] } {
  const shown: string[] = [];
  const loads: string[] = [];
  const supported = () => opts.supported ?? true;
  const load = Object.assign(
    (p: Parameters<TossAdSdk['load']>[0]) => {
      loads.push(p.options.adGroupId);
      if (opts.load === 'error') p.onError(new Error('no fill'));
      else if (opts.load === 'blocked') p.onError({ code: 1005, message: '광고 제한 지면' });
      else if (opts.load !== 'never') p.onEvent({ type: 'loaded' });
      return () => undefined;
    },
    { isSupported: supported },
  );
  const show = Object.assign(
    (p: Parameters<TossAdSdk['show']>[0]) => {
      shown.push(p.options.adGroupId);
      for (const type of opts.show ?? []) p.onEvent(type === 'userEarnedReward' ? { type, data: { unitType: 'food', unitAmount: 1 } } : ({ type } as ShowEvent));
      return () => undefined;
    },
    { isSupported: supported },
  );
  return { load, show, shown, loads };
}

const groups = async (placement: string) => (placement === 'home_mission' ? 'ait-ad-1' : null);

describe('토스 진동', () => {
  it('가벼운 진동을 한 번 부른다', () => {
    const generateHapticFeedback = jest.fn(() => Promise.resolve());
    createTossHaptics({ generateHapticFeedback }).light();
    expect(generateHapticFeedback).toHaveBeenCalledWith({ type: 'basicWeak' });
  });

  it('진동을 못 써도 화면을 막지 않는다', async () => {
    const thrown = jest.fn(() => {
      throw new Error('unsupported');
    });
    expect(() => createTossHaptics({ generateHapticFeedback: thrown }).light()).not.toThrow();
    expect(() => createTossHaptics({ generateHapticFeedback: () => Promise.reject(new Error('no')) }).light()).not.toThrow();
    await Promise.resolve();
  });
});

describe('토스 보상형 광고', () => {
  it('끝까지 봐서 보상 이벤트가 오면 rewarded', async () => {
    const sdk = fakeSdk({ show: ['show', 'impression', 'userEarnedReward', 'dismissed'] });
    expect(await createTossAds({ sdk, adGroupIdFor: groups }).showRewarded('home_mission')).toEqual({ rewarded: true });
    expect(sdk.shown).toEqual(['ait-ad-1']);
  });

  it('중간에 닫거나 못 띄우면 보상이 없다', async () => {
    expect(await createTossAds({ sdk: fakeSdk({ show: ['show', 'dismissed'] }), adGroupIdFor: groups }).showRewarded('home_mission')).toEqual({ rewarded: false, reason: 'closed_early' });
    expect(await createTossAds({ sdk: fakeSdk({ show: ['failedToShow'] }), adGroupIdFor: groups }).showRewarded('home_mission')).toEqual({ rewarded: false, reason: 'unavailable' });
    expect(await createTossAds({ sdk: fakeSdk({ load: 'error' }), adGroupIdFor: groups }).showRewarded('home_mission')).toEqual({ rewarded: false, reason: 'not_loaded' });
    // 광고가 끝내 안 불러와지면 정해진 시간 뒤 끝낸다 (Granite jest 프리셋은 가짜 타이머)
    const pending = createTossAds({ sdk: fakeSdk({ load: 'never' }), adGroupIdFor: groups, timeoutMs: 10 }).showRewarded('home_mission');
    await jest.advanceTimersByTimeAsync(10);
    expect(await pending).toEqual({ rewarded: false, reason: 'not_loaded' });
  });

  it('지원하지 않는 기기나 광고 그룹이 없는 자리는 띄우지 않는다', async () => {
    const sdk = fakeSdk({ supported: false });
    expect(await createTossAds({ sdk, adGroupIdFor: groups }).showRewarded('home_mission')).toEqual({ rewarded: false, reason: 'unavailable' });
    expect(await createTossAds({ sdk: fakeSdk({}), adGroupIdFor: groups }).showRewarded('quiz_retry')).toEqual({ rewarded: false, reason: 'unavailable' });
  });

  it('에러 1005(광고 제한 지면)면 광고를 낼 수 없다고 알리고 다시 부르지 않는다', async () => {
    const sdk = fakeSdk({ load: 'blocked', show: ['userEarnedReward', 'dismissed'] });
    const ads = createTossAds({ sdk, adGroupIdFor: groups });
    expect(await ads.isAvailable('home_mission')).toBe(false);
    expect(await ads.showRewarded('home_mission')).toEqual({ rewarded: false, reason: 'unavailable' });
    expect(sdk.loads).toEqual(['ait-ad-1']);
    expect(sdk.shown).toEqual([]);
  });

  it('미리 불러 두면 띄울 때 다시 불러오지 않고, 다른 오류는 광고 버튼을 숨기지 않는다', async () => {
    const sdk = fakeSdk({ show: ['userEarnedReward', 'dismissed'] });
    const ads = createTossAds({ sdk, adGroupIdFor: groups });
    expect(await ads.isAvailable('home_mission')).toBe(true);
    expect(await ads.showRewarded('home_mission')).toEqual({ rewarded: true });
    expect(sdk.loads).toEqual(['ait-ad-1']);
    expect(await createTossAds({ sdk: fakeSdk({ load: 'error' }), adGroupIdFor: groups }).isAvailable('home_mission')).toBe(true);
    expect(await createTossAds({ sdk: fakeSdk({}), adGroupIdFor: groups }).isAvailable('quiz_retry')).toBe(false);
  });

  it('광고 그룹 id 는 서버 설정을 한 번 받아 쓰고, 실패하면 다시 받는다', async () => {
    let calls = 0;
    const resolve = adGroupResolver(async (): Promise<{ placement: string; adUnitIds: Record<string, string> }[]> => {
      calls += 1;
      if (calls === 1) throw new Error('offline');
      return [{ placement: 'home_mission', adUnitIds: { toss_ads: 'g1' } }, { placement: 'roulette_extra', adUnitIds: {} }];
    });
    await expect(resolve('home_mission')).rejects.toThrow('offline');
    expect(await resolve('home_mission')).toBe('g1');
    expect(await resolve('roulette_extra')).toBeNull();
    expect(calls).toBe(2);
  });
});

describe('토스 저장소·공유', () => {
  it('저장소 키에 앱 이름을 붙인다', async () => {
    const mem = new Map<string, string>();
    const storage = createTossStorage({ getItem: async (k) => mem.get(k) ?? null, setItem: async (k, v) => void mem.set(k, v), removeItem: async (k) => void mem.delete(k) });
    await storage.setItem('quiz.daily.2026-12-18', '{}');
    expect([...mem.keys()]).toEqual(['dukbune.quiz.daily.2026-12-18']);
    expect(await storage.getItem('quiz.daily.2026-12-18')).toBe('{}');
  });

  it('초대 메시지 끝에 토스 공유 링크를 붙인다', async () => {
    const sent: string[] = [];
    await createTossShare({ getTossShareLink: async (p) => `https://toss.im/_m/x?deep_link_value=${p}`, share: async (m) => void sent.push(m.message) }).invite({ message: '같이 키워요' });
    expect(sent).toEqual(['같이 키워요\nhttps://toss.im/_m/x?deep_link_value=intoss://dukbune']);
  });
});

function fakeClient(opts: { session?: boolean; invoke?: { data: unknown; error: unknown } }) {
  const setSession = jest.fn(async () => ({ error: null }));
  const invoke = jest.fn(async () => opts.invoke ?? { data: { access_token: 'a', refresh_token: 'r' }, error: null });
  const client = {
    functions: { invoke },
    auth: { setSession, signOut: jest.fn(async () => ({ error: null })), getSession: async () => ({ data: { session: opts.session ? {} : null } }) },
  } as unknown as ApiClient;
  return { client, setSession, invoke };
}

describe('토스 로그인 어댑터', () => {
  it('인가 코드를 서버에 보내고 받은 세션을 저장한다', async () => {
    const { client, setSession, invoke } = fakeClient({});
    await createTossAuth({ sdk: { appLogin: async () => ({ authorizationCode: 'c', referrer: 'SANDBOX' }) }, client }).signIn('toss');
    expect(invoke).toHaveBeenCalledWith('toss-login', { body: { authorizationCode: 'c', referrer: 'SANDBOX' } });
    expect(setSession).toHaveBeenCalledWith({ access_token: 'a', refresh_token: 'r' });
  });

  it('로그인 창을 닫거나 서버가 실패하면 이유를 알려 준다', async () => {
    const { client } = fakeClient({});
    await expect(createTossAuth({ sdk: { appLogin: async () => Promise.reject(new Error('closed')) }, client }).signIn('toss')).rejects.toMatchObject({ reason: 'cancelled' });
    const failed = fakeClient({ invoke: { data: { error: 'toss_login_expired' }, error: new Error('Edge Function returned a non-2xx status code') } });
    await expect(createTossAuth({ sdk: { appLogin: async () => ({ authorizationCode: 'c', referrer: 'DEFAULT' }) }, client: failed.client }).signIn('toss')).rejects.toBeInstanceOf(TossLoginError);
    expect(failed.setSession).not.toHaveBeenCalled();
  });
});

describe('세션 확인', () => {
  const child = <Text>앱 화면</Text>;

  it('가짜 API 로 돌 때는 바로 화면을 그린다', () => {
    render(<PlatformProvider platform={createMockPlatform({ channel: 'toss' })}><TossSessionGate client={null}>{child}</TossSessionGate></PlatformProvider>);
    expect(screen.getByText('앱 화면')).toBeTruthy();
  });

  const loginPlatform = (failFirst: boolean) => {
    const calls = { n: 0 };
    const platform = createMockPlatform({
      channel: 'toss',
      auth: {
        signIn: async () => {
          calls.n += 1;
          if (failFirst && calls.n === 1) throw new TossLoginError('x', 'cancelled');
        },
        signOut: async () => undefined,
      },
    });
    return { platform, calls };
  };

  it('세션이 없으면 로그인을 바로 띄우지 않고 서비스 소개부터 보여 준다 (토스 검수)', async () => {
    const { client } = fakeClient({ session: false });
    const { platform, calls } = loginPlatform(false);
    render(<PlatformProvider platform={platform}><TossSessionGate client={client}>{child}</TossSessionGate></PlatformProvider>);
    await screen.findByTestId('toss-intro');
    expect(screen.getByText('덕분에')).toBeTruthy();
    expect(calls.n).toBe(0);
    fireEvent.press(screen.getByTestId('toss-login-start'));
    await screen.findByText('앱 화면');
    expect(calls.n).toBe(1);
  });

  it('로그인을 거절하면 안내를 보이고 다시 누를 수 있다', async () => {
    const { client } = fakeClient({ session: false });
    const { platform, calls } = loginPlatform(true);
    render(<PlatformProvider platform={platform}><TossSessionGate client={client}>{child}</TossSessionGate></PlatformProvider>);
    fireEvent.press(await screen.findByTestId('toss-login-start'));
    await screen.findByText('덕분에를 쓰려면 토스 로그인이 필요해요');
    fireEvent.press(screen.getByTestId('toss-login-start'));
    await screen.findByText('앱 화면');
    await waitFor(() => expect(calls.n).toBe(2));
  });

  it('세션이 있으면 소개 없이 바로 화면을 그린다', async () => {
    const { client } = fakeClient({ session: true });
    const { platform, calls } = loginPlatform(false);
    render(<PlatformProvider platform={platform}><TossSessionGate client={client}>{child}</TossSessionGate></PlatformProvider>);
    await screen.findByText('앱 화면');
    expect(calls.n).toBe(0);
  });
});
