import { describe, expect, it, vi } from 'vitest';
import { fetchWithTimeout } from './client';

/** 끊을 때까지 답이 없는 서버 */
const hanging = vi.fn((_: unknown, init?: RequestInit) => new Promise<Response>((_r, reject) => init?.signal?.addEventListener('abort', () => reject(new Error('aborted')))));

describe('fetchWithTimeout', () => {
  it('답이 없으면 정한 시간 뒤에 끊는다', async () => {
    await expect(fetchWithTimeout(hanging as unknown as typeof fetch, 10)('https://example.test')).rejects.toThrow('aborted');
  });

  it('부른 쪽이 끊어도 끊긴다', async () => {
    const c = new AbortController();
    const p = fetchWithTimeout(hanging as unknown as typeof fetch, 60_000)('https://example.test', { signal: c.signal });
    c.abort();
    await expect(p).rejects.toThrow('aborted');
  });

  it('답이 오면 그대로 돌려준다', async () => {
    const res = new Response('ok');
    expect(await fetchWithTimeout((async () => res) as typeof fetch, 10)('https://example.test')).toBe(res);
  });
});
