import 'server-only';

import { kstStartOfDay } from '@/lib/format';
import { serviceDb } from '@/lib/supabase/service-db';
import type { ServiceId } from '@/lib/services';

export const PENDING_REDEMPTION = ['reserved', 'requested', 'unknown'] as const;

export type Overview = {
  totalUsers: number;
  signupsToday: number;
  signupsYesterday: number;
  pendingRedemptions: number;
  openInquiries: number;
};

async function count(q: PromiseLike<{ count: number | null; error: { message: string } | null }>): Promise<number> {
  const { count: n, error } = await q;
  if (error) throw new Error(error.message);
  return n ?? 0;
}

/** 지금 DB 만으로 셀 수 있는 숫자. 단계 전환율은 2단계(이벤트 기록) 뒤에 더한다. */
export async function getOverview(id: ServiceId): Promise<Overview> {
  const db = serviceDb(id);
  const head = { count: 'exact' as const, head: true };
  const [totalUsers, signupsToday, signupsYesterday, pendingRedemptions, openInquiries] = await Promise.all([
    count(db.from('users').select('id', head).neq('status', 'withdrawn')),
    count(db.from('users').select('id', head).gte('created_at', kstStartOfDay(0))),
    count(db.from('users').select('id', head).gte('created_at', kstStartOfDay(1)).lt('created_at', kstStartOfDay(0))),
    count(db.from('redemptions').select('id', head).in('status', [...PENDING_REDEMPTION])),
    count(db.from('support_inquiries').select('id', head).eq('status', 'open')),
  ]);
  return { totalUsers, signupsToday, signupsYesterday, pendingRedemptions, openInquiries };
}
