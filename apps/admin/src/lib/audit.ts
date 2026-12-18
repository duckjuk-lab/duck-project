import 'server-only';

import type { Json } from '@dukbune/api';

import { controlDb } from './supabase/service-db';

/** 운영자가 바꾼 모든 것을 남긴다: 누가, 언제, 어느 서비스의 무엇을, 전후 값, 사유. */
export async function audit(entry: {
  adminId: string;
  service: string;
  action: string;
  table?: string;
  targetId?: string | number;
  before?: unknown;
  after?: unknown;
  reason?: string;
}) {
  const { error } = await controlDb()
    .from('admin_audit')
    .insert({
      admin_id: entry.adminId,
      service: entry.service,
      action: entry.action,
      target_table: entry.table ?? null,
      target_id: entry.targetId == null ? null : String(entry.targetId),
      before: (entry.before ?? null) as Json,
      after: (entry.after ?? null) as Json,
      reason: entry.reason ?? null,
    });
  // 기록이 안 되면 조작을 숨긴 셈이 되므로 실패를 그대로 올린다.
  if (error) throw new Error(`감사 로그를 남기지 못했어요: ${error.message}`);
}
