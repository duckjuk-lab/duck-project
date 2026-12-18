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

/** Supabase 클라이언트. 포인트·먹이 지급은 늘 서버 RPC 가 하고, 앱은 요청만 한다 */
export function createApiClient(config: ApiConfig): ApiClient {
  return createClient<Database>(config.supabaseUrl, config.supabaseKey, {
    auth: {
      storage: config.storage,
      persistSession: true,
      autoRefreshToken: true,
      detectSessionInUrl: false,
    },
  });
}
