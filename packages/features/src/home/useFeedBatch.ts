import { useCallback, useEffect, useRef, useState } from 'react';
import { useFeed } from '../app/server';

/** 연달아 누른 먹이를 모아 한 번에 보내는 시간 (서버 요청 수 절약) */
const batchWindowMs = 600;

/**
 * 먹이 주기. 누를 때마다 화면은 바로 바뀌고, 잠깐 모았다가 서버에 한 번 보낸다.
 * food: 지금 가진 먹이 (서버 값). 모자라면 false 를 돌려준다.
 */
export function useFeedBatch(food: number) {
  const feed = useFeed();
  const [pending, setPending] = useState(0);
  const pendingRef = useRef(0);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const flush = useCallback(() => {
    timer.current = null;
    const count = pendingRef.current;
    if (count <= 0) return;
    feed.mutate(count, {
      onSettled: () => {
        pendingRef.current -= count;
        setPending(pendingRef.current);
      },
    });
  }, [feed]);

  useEffect(
    () => () => {
      if (timer.current) clearTimeout(timer.current);
    },
    [],
  );

  const feedOnce = useCallback((): boolean => {
    if (food - pendingRef.current <= 0) return false;
    pendingRef.current += 1;
    setPending(pendingRef.current);
    if (timer.current) clearTimeout(timer.current);
    timer.current = setTimeout(flush, batchWindowMs);
    return true;
  }, [food, flush]);

  return { feedOnce, pending, failed: feed.isError };
}
