import { useCallback, useEffect, useState, type PropsWithChildren } from 'react';
import { ActivityIndicator, View } from 'react-native';
import type { ApiClient } from '@dukbune/api';
import { usePlatform } from '@dukbune/platform';
import { Emoji, colors, PrimaryCta, space, Text } from '@dukbune/ui';
import { TossLoginError } from './adapters/auth';

const logoEmojiSize = 72;

type State = { kind: 'checking' } | { kind: 'intro'; message: string | null } | { kind: 'signing_in' } | { kind: 'ready' };

/** 인트로에서 보여 줄 서비스 소개 (토스 검수: 토스 로그인 전에 어떤 서비스인지 설명한다) */
const introLines = ['내 펫을 골라 매일 같이 키워요', '출석하고 퀴즈를 풀면 먹이를 받아요', '먹이를 주면 펫이 조금씩 자라요'];

/**
 * 세션이 있으면 바로 화면(features)을 그린다.
 * 없으면 서비스 소개(인트로)를 먼저 보여 주고, 사용자가 "토스로 시작하기" 를 누를 때 토스 로그인을 한다.
 * 토스 검수: 진입하자마자 토스 로그인을 자동으로 띄우면 안 된다.
 * 가짜 API 로 돌 때(client 없음)는 바로 통과한다.
 */
export function TossSessionGate({ client, children }: PropsWithChildren<{ client: ApiClient | null }>) {
  const platform = usePlatform();
  const [state, setState] = useState<State>(client ? { kind: 'checking' } : { kind: 'ready' });

  useEffect(() => {
    if (!client) return;
    let alive = true;
    client.auth
      .getSession()
      .then(({ data }) => alive && setState(data.session ? { kind: 'ready' } : { kind: 'intro', message: null }))
      .catch(() => alive && setState({ kind: 'intro', message: null }));
    return () => {
      alive = false;
    };
  }, [client]);

  const start = useCallback(async () => {
    setState({ kind: 'signing_in' });
    try {
      await platform.auth.signIn('toss');
      setState({ kind: 'ready' });
    } catch (e) {
      const reason = e instanceof TossLoginError ? e.reason : 'server';
      setState({
        kind: 'intro',
        message: reason === 'cancelled' ? '덕분에를 쓰려면 토스 로그인이 필요해요' : reason === 'expired' ? '로그인 시간이 지났어요. 다시 해 주세요' : '잠시 연결이 안 돼요. 다시 해 주세요',
      });
    }
  }, [platform]);

  if (state.kind === 'ready') return <>{children}</>;
  if (state.kind === 'checking') {
    return (
      <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: colors.surface }}>
        <ActivityIndicator color={colors.primary} accessibilityLabel="불러오는 중" />
      </View>
    );
  }
  return (
    <View style={{ flex: 1, padding: space.s20, backgroundColor: colors.surface }} testID="toss-intro">
      <View style={{ flex: 1, justifyContent: 'center' }}>
        <Emoji name="baby-chick" size={logoEmojiSize} />
        <Text size="headline1" weight="heavy" accessibilityRole="header" style={{ marginTop: space.s16 }}>
          덕분에
        </Text>
        <View style={{ marginTop: space.s12, gap: space.s8 }}>
          {introLines.map((line) => (
            <Text key={line} color="sub" keepAll>
              {line}
            </Text>
          ))}
        </View>
      </View>
      {state.kind === 'intro' && state.message ? (
        <Text size="label" color="sub" align="center" announce="show" style={{ marginBottom: space.s12 }}>
          {state.message}
        </Text>
      ) : null}
      {state.kind === 'signing_in' ? (
        <ActivityIndicator color={colors.primary} accessibilityLabel="로그인하는 중" style={{ marginBottom: space.s16 }} />
      ) : (
        <PrimaryCta label="토스로 시작하기" testID="toss-login-start" onPress={() => void start()} />
      )}
    </View>
  );
}
