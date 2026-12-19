import { useCallback, useEffect, useRef, useState } from 'react';
import { useFeed } from '../app/server';

/** 연달아 누른 먹이를 모아 한 번에 보내는 시간 (서버 요청 수 절약) */
const batchWindowMs = 600;

/**
 * 먹이 주기. 누를 때마다 화면은 바로 바뀌고, 잠깐 모았다가 서버에 한 번 보낸다.
 * food: 지금 가진 먹이 (서버 값). 모자라면 false 를 돌려준다.
 * onFail: 서버에 남기지 못했을 때. 화면 숫자는 서버 값으로 되돌아간다.
 */
export function useFeedBatch(food: number, onFail: () => void) {
  const { mutateAsync } = useFeed();
  /** 화면에 먼저 반영한 수 = 아직 안 보낸 것 + 보내는 중인 것 */
  const [pending, setPending] = useState(0);
  const pendingRef = useRef(0);
  /** 아직 안 보낸 수. 보내는 중인 것을 또 세면 두 번 먹인다 */
  const unsentRef = useRef(0);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const flush = () => {
    if (timer.current) clearTimeout(timer.current);
    timer.current = null;
    const count = unsentRef.current;
    if (count <= 0) return;
    unsentRef.current = 0;
    // mutate 의 콜백은 마지막 호출 것만 불려서, 겹쳐 보낼 수 있게 약속(Promise)으로 기다린다
    void mutateAsync(count)
      .catch(onFail)
      .finally(() => {
        pendingRef.current -= count;
        setPending(pendingRef.current);
      });
  };
  const flushRef = useRef(flush);
  useEffect(() => {
    flushRef.current = flush;
  });

  // 모으는 중에 화면을 떠나도 누른 먹이는 보낸다
  useEffect(() => () => flushRef.current(), []);

  const feedOnce = useCallback((): boolean => {
    if (food - pendingRef.current <= 0) return false;
    pendingRef.current += 1;
    unsentRef.current += 1;
    setPending(pendingRef.current);
    if (timer.current) clearTimeout(timer.current);
    timer.current = setTimeout(() => flushRef.current(), batchWindowMs);
    return true;
  }, [food]);

  return { feedOnce, pending };
}
