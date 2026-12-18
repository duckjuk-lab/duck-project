import 'server-only';

import type { Database } from '@dukbune/api';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';

import { serviceById, type ServiceId } from '../services';
import { requiredEnv } from './env';

export type ServiceDb = SupabaseClient<Database>;

const cache = new Map<ServiceId, ServiceDb>();

/**
 * 서비스 DB (service_role). RLS 를 건너뛰므로 서버에서만, 권한 확인 뒤에만 쓴다.
 * 운영자 목록(admin_members)과 감사 로그도 지금은 덕분에 DB 에 있다.
 */
export function serviceDb(id: ServiceId): ServiceDb {
  let db = cache.get(id);
  if (!db) {
    const { envPrefix } = serviceById(id);
    db = createClient<Database>(
      requiredEnv(`${envPrefix}_SUPABASE_URL`),
      requiredEnv(`${envPrefix}_SUPABASE_SERVICE_ROLE_KEY`),
      { auth: { persistSession: false, autoRefreshToken: false } },
    );
    cache.set(id, db);
  }
  return db;
}

/** 운영자·감사 로그가 사는 DB */
export const controlDb = () => serviceDb('dukbune');
