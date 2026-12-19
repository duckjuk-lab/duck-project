import { useEffect, useState } from 'react';
import { ActivityIndicator, View } from 'react-native';
import { Announce, colors, EmptyState, PrimaryCta, space, Text } from '@dukbune/ui';

/** 이만큼 지나도 답이 없으면 느리다고 알린다 */
const slowAfterMs = 5000;

interface LoadableQuery {
  data: unknown;
  isError: boolean;
  refetch: () => unknown;
}

export interface Load {
  state: 'loading' | 'error' | 'ready';
  retry: () => void;
}

/**
 * 화면에 꼭 필요한 데이터를 묶어 본다. 하나라도 없으면 화면 대신 LoadView 를 그린다.
 * 없는 값을 0P·배고픔으로 보여 주면 포인트가 사라진 줄 안다. 한 번 받은 뒤에는 다시 읽기가 실패해도 받은 값을 계속 보여 준다.
 */
export function loadOf(...queries: LoadableQuery[]): Load {
  const missing = queries.filter((q) => q.data === undefined);
  return {
    state: missing.length === 0 ? 'ready' : missing.some((q) => q.isError) ? 'error' : 'loading',
    retry: () => missing.forEach((q) => void q.refetch()),
  };
}

/** 불러오는 중(오래 걸리면 느리다고 알림) 또는 연결 실패 + 다시 시도 */
export function LoadView({ load }: { load: Load }) {
  return load.state === 'error' ? <LoadError onRetry={load.retry} /> : <Loading />;
}

function Loading() {
  const [slow, setSlow] = useState(false);
  useEffect(() => {
    const t = setTimeout(() => setSlow(true), slowAfterMs);
    return () => clearTimeout(t);
  }, []);
  return (
    <View style={{ flexGrow: 1, alignItems: 'center', justifyContent: 'center', padding: space.s48 }} testID="loading">
      <ActivityIndicator color={colors.primary} accessibilityLabel="불러오는 중" />
      {slow ? (
        <Text size="label" color="sub" align="center" keepAll announce="show" style={{ marginTop: space.s16 }}>
          연결이 느려요. 조금만 기다려 주세요
        </Text>
      ) : null}
    </View>
  );
}

function LoadError({ onRetry }: { onRetry: () => void }) {
  return (
    <View style={{ flexGrow: 1, justifyContent: 'center' }} accessibilityLiveRegion="polite" testID="load-error">
      <Announce text="잠시 연결이 안 돼요. 인터넷 연결을 확인하고 다시 시도해 주세요" />
      <EmptyState
        art="deogi"
        title="잠시 연결이 안 돼요"
        message="인터넷 연결을 확인하고 다시 시도해 주세요"
        action={<PrimaryCta inCard label="다시 시도" onPress={onRetry} testID="load-retry" />}
      />
    </View>
  );
}
