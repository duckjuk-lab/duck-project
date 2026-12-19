import { createClient, type SupabaseClient } from '@supabase/supabase-js';
import type { Database } from './database.types';

export type ApiClient = SupabaseClient<Database>;

/** supabase-js 가 세션을 저장할 곳. @dukbune/platform 의 StorageService 를 그대로 넘기면 된다 */
export interface SessionStorage {
  getItem(key: string): Promise<string | null>;
  setItem(key: string, value: string): Promise<void>;
  removeItem(key: string): Promise<void>;
}

export interface ApiConfig {
  supabaseUrl: string;
  /** Publishable key (anon). 비밀 키는 앱에 넣지 않는다 */
  supabaseKey: string;
  storage: SessionStorage;
}

/** 이 시간 안에 답이 없으면 끊는다. 없으면 끊긴 연결에서 '불러오는 중'이 끝나지 않는다 */
const requestTimeoutMs = 10_000;

/** 시간 제한을 둔 fetch. 부른 쪽이 준 signal 도 그대로 따른다 */
export function fetchWithTimeout(fetchImpl: typeof fetch = fetch, timeoutMs = requestTimeoutMs): typeof fetch {
  return async (input, init) => {
    const controller = new AbortController();
    const abort = () => controller.abort();
    if (init?.signal?.aborted) abort();
    init?.signal?.addEventListener('abort', abort);
    const timer = setTimeout(abort, timeoutMs);
    try {
      return await fetchImpl(input as Request, { ...init, signal: controller.signal } as RequestInit);
    } finally {
      clearTimeout(timer);
      init?.signal?.removeEventListener('abort', abort);
    }
  };
}

/** Supabase 클라이언트. 포인트·먹이 지급은 늘 서버 RPC 가 하고, 앱은 요청만 한다 */
export function createApiClient(config: ApiConfig): ApiClient {
  return createClient<Database>(config.supabaseUrl, config.supabaseKey, {
    global: { fetch: fetchWithTimeout() },
    auth: {
      storage: config.storage,
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: false,
    },
  });
}
