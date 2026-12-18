import 'server-only';

import { maybe, must } from '@/lib/action';
import type { ServiceId } from '@/lib/services';
import { serviceDb } from '@/lib/supabase/service-db';

export type TimelineItem = { at: string; kind: '가입' | '적립' | '사용' | '교환' | '문의' | '운영'; text: string };

const SOURCE_LABEL: Record<string, string> = {
  mission: '미션', redemption: '교환 사용', redemption_refund: '교환 환원', provider: '오퍼월', admin: '운영자 조정',
  ad: '광고', attendance: '출석', quiz: '퀴즈', roulette: '룰렛',
};

export async function getMember(service: ServiceId, userId: string) {
  const db = serviceDb(service);
  const [user, found, wallets, ledger, redemptions, inquiries, audits] = await Promise.all([
    db.from('users').select('id, status, created_at').eq('id', userId).maybeSingle().then(maybe),
    db.rpc('admin_find_users', { p_query: userId }).then(must),
    db.from('wallets').select('currency, balance').eq('user_id', userId).then(must),
    db.from('wallet_ledger').select('id, currency, delta, balance_after, source, created_at').eq('user_id', userId).order('created_at', { ascending: false }).limit(100).then(must),
    db.from('redemptions').select('id, cost, status, created_at, product:reward_products(name)').eq('user_id', userId).order('created_at', { ascending: false }).limit(50).then(must),
    db.from('support_inquiries').select('id, kind, body, status, created_at').eq('user_id', userId).order('created_at', { ascending: false }).limit(50).then(must),
    db.from('admin_audit').select('action, reason, created_at').eq('target_table', 'users').eq('target_id', userId).order('created_at', { ascending: false }).limit(50).then(must),
  ]);
  if (!user) return null;

  const timeline: TimelineItem[] = [
    { at: user.created_at, kind: '가입' as const, text: '가입했어요' },
    ...ledger.map((l): TimelineItem => ({
      at: l.created_at,
      kind: l.delta > 0 ? '적립' : '사용',
      text: `${SOURCE_LABEL[l.source] ?? l.source} ${l.delta > 0 ? '+' : ''}${l.delta.toLocaleString('ko-KR')}${l.currency === 'point' ? 'P' : ' 먹이'} (잔액 ${l.balance_after.toLocaleString('ko-KR')})`,
    })),
    ...redemptions.map((r): TimelineItem => ({ at: r.created_at, kind: '교환', text: `${r.product?.name ?? '상품'} ${r.cost.toLocaleString('ko-KR')}P · ${r.status}` })),
    ...inquiries.map((q): TimelineItem => ({ at: q.created_at, kind: '문의', text: `${q.body.slice(0, 40)}${q.body.length > 40 ? '…' : ''} · ${q.status === 'open' ? '미답변' : '답변함'}` })),
    ...audits.map((a): TimelineItem => ({ at: a.created_at, kind: '운영', text: `${a.action}${a.reason ? ` · ${a.reason}` : ''}` })),
  ].sort((a, b) => b.at.localeCompare(a.at));

  return {
    user,
    email: found[0]?.email ?? null,
    point: wallets.find((w) => w.currency === 'point')?.balance ?? 0,
    care: wallets.find((w) => w.currency === 'care')?.balance ?? 0,
    timeline,
  };
}
