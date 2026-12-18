import { useCallback, useEffect, useState, type PropsWithChildren } from 'react';
import { ActivityIndicator, View } from 'react-native';
import type { ApiClient } from '@dukbune/api';
import { usePlatform } from '@dukbune/platform';
import { colors, PrimaryCta, space, Text } from '@dukbune/ui';
import { TossLoginError } from './adapters/auth';

type State = { kind: 'checking' } | { kind: 'ready' } | { kind: 'failed'; message: string };

/**
 * 세션이 없으면 토스 로그인부터 한다. 화면(features)은 로그인된 뒤에만 그린다.
 * 가짜 API 로 돌 때(client 없음)는 바로 통과한다.
 */
export function TossSessionGate({ client, children }: PropsWithChildren<{ client: ApiClient | null }>) {
  const platform = usePlatform();
  const [state, setState] = useState<State>(client ? { kind: 'checking' } : { kind: 'ready' });

  const run = useCallback(async () => {
    if (!client) return;
    setState({ kind: 'checking' });
    try {
      const { data } = await client.auth.getSession();
      if (!data.session) await platform.auth.signIn('toss');
      setState({ kind: 'ready' });
    } catch (e) {
      const reason = e instanceof TossLoginError ? e.reason : 'server';
      setState({
        kind: 'failed',
        message: reason === 'cancelled' ? '덕분에를 쓰려면 토스 로그인이 필요해요' : reason === 'expired' ? '로그인 시간이 지났어요. 다시 해 주세요' : '잠시 연결이 안 돼요',
      });
    }
  }, [client, platform]);

  useEffect(() => {
    void run();
  }, [run]);

  if (state.kind === 'ready') return <>{children}</>;
  if (state.kind === 'checking') {
    return (
      <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: colors.surface }}>
        <ActivityIndicator color={colors.primary} accessibilityLabel="로그인하는 중" />
      </View>
    );
  }
  return (
    <View style={{ flex: 1, justifyContent: 'center', padding: space.s20, backgroundColor: colors.surface }}>
      <Text size="title4" weight="heavy" align="center" accessibilityLiveRegion="polite">
        {state.message}
      </Text>
      <View style={{ height: space.s24 }} />
      <PrimaryCta label="토스로 로그인" testID="toss-login-retry" onPress={() => void run()} />
    </View>
  );
}
