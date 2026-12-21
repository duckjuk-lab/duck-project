import Link from 'next/link';

import { ActionForm, SubmitButton } from '@/components/ui/action-form';
import { Badge } from '@/components/ui/badge';
import { Card, CardTitle, Empty } from '@/components/ui/card';
import { Field, Input } from '@/components/ui/field';
import { SidePanel } from '@/components/ui/side-panel';
import { Table, Td, Th } from '@/components/ui/table';
import { maybe, must } from '@/lib/action';
import type { Admin } from '@/lib/auth';
import { fmtDateTime, fmtNumber, shortId } from '@/lib/format';
import { can } from '@/lib/roles';
import type { ServiceId } from '@/lib/services';
import { serviceDb } from '@/lib/supabase/service-db';
import { PENDING_REDEMPTION } from '../overview/data';
import { reviewRedemption, updateProduct } from './actions';

const STATUS: Record<string, { label: string; tone: 'gray' | 'blue' | 'green' | 'orange' | 'red' }> = {
  reserved: { label: '검토 대기', tone: 'blue' },
  requested: { label: '발송 요청', tone: 'blue' },
  unknown: { label: '결과 확인 필요', tone: 'orange' },
  succeeded: { label: '승인', tone: 'green' },
  failed: { label: '거절·환원', tone: 'red' },
};

export async function ExchangeTools({ service, admin, query }: { service: ServiceId; admin: Admin; query: Record<string, string | undefined> }) {
  const db = serviceDb(service);
  const tab = query.tab === 'done' ? 'done' : 'pending';
  const base = `/${service}/exchange`;

  let list = db.from('redemptions').select('id, user_id, cost, status, provider_ref, created_at, product:reward_products(name)').order('created_at', { ascending: tab === 'pending' }).limit(100);
  list = tab === 'pending' ? list.in('status', [...PENDING_REDEMPTION]) : list.in('status', ['succeeded', 'failed']);
  const [rows, products] = await Promise.all([
    list.then(must),
    db.from('reward_products').select('id, name, point_cost, stock, enabled, app_id').order('point_cost').then(must),
  ]);
  const holds = rows.length
    ? must(await db.from('admin_audit').select('target_id, reason, created_at').eq('action', 'redemption.hold').in('target_id', rows.map((r) => r.id)).order('created_at', { ascending: false }))
    : [];
  const holdOf = (id: string) => holds.find((h) => h.target_id === id);
  // 방금 처리해서 목록에서 빠진 건도 패널에 남겨 결과를 보여 준다
  const selected = query.r
    ? rows.find((r) => r.id === query.r)
      ?? (/^[0-9a-f-]{36}$/i.test(query.r) ? maybe(await db.from('redemptions').select('id, user_id, cost, status, provider_ref, created_at, product:reward_products(name)').eq('id', query.r).maybeSingle()) : null)
    : null;
  const canReview = can(admin.role, 'exchange.review');
  const canEditProducts = can(admin.role, 'products.edit');

  return (
    <>
      <Card>
        <CardTitle aside={
          <div className="flex gap-1 rounded-[10px] bg-bg p-1 text-[13px] font-semibold">
            <Link href={base} className={tab === 'pending' ? 'rounded-lg bg-surface-strong px-3 py-1.5' : 'px-3 py-1.5 text-ink-3'}>대기</Link>
            <Link href={`${base}?tab=done`} className={tab === 'done' ? 'rounded-lg bg-surface-strong px-3 py-1.5' : 'px-3 py-1.5 text-ink-3'}>처리됨</Link>
          </div>
        }>교환 검토</CardTitle>
        {rows.length === 0 ? <Empty>{tab === 'pending' ? '검토할 교환이 없어요.' : '처리한 교환이 아직 없어요.'}</Empty> : (
          <Table>
            <thead><tr><Th>신청</Th><Th>회원</Th><Th>상품</Th><Th className="text-right">포인트</Th><Th>상태</Th><Th /></tr></thead>
            <tbody>
              {rows.map((r) => {
                const hold = holdOf(r.id);
                const st = STATUS[r.status] ?? { label: r.status, tone: 'gray' as const };
                return (
                  <tr key={r.id}>
                    <Td className="text-ink-2">{fmtDateTime(r.created_at)}</Td>
                    <Td><Link prefetch={false} className="text-accent hover:underline" href={`/${service}/members/${r.user_id}`}>{shortId(r.user_id)}</Link></Td>
                    <Td>{r.product?.name ?? '–'}</Td>
                    <Td className="text-right font-semibold">{fmtNumber(r.cost)}P</Td>
                    <Td><span className="flex items-center gap-1.5"><Badge tone={st.tone}>{st.label}</Badge>{hold && tab === 'pending' && <Badge tone="orange">보류</Badge>}</span></Td>
                    <Td className="text-right"><Link prefetch={false} href={`${base}?${tab === 'done' ? 'tab=done&' : ''}r=${r.id}`} scroll={false} className="text-[13px] font-semibold text-accent">열기</Link></Td>
                  </tr>
                );
              })}
            </tbody>
          </Table>
        )}
      </Card>

      <Card className="mt-6">
        <CardTitle>상품·재고</CardTitle>
        <Table>
          <thead><tr><Th>상품</Th><Th>포인트</Th><Th>재고</Th><Th>판매</Th><Th /></tr></thead>
          <tbody>
            {products.map((p) => (
              <tr key={p.id}>
                <Td><div className="font-semibold">{p.name}</div><div className="text-[12px] text-ink-3">{p.app_id ?? '앱 연결 없음'}</div></Td>
                <Td colSpan={4} className="p-0">
                  <ActionForm action={updateProduct} className="flex flex-wrap items-center gap-3 px-4 py-2">
                    <input type="hidden" name="service" value={service} />
                    <input type="hidden" name="id" value={p.id} />
                    <Input name="point_cost" type="number" min={1} defaultValue={p.point_cost} className="h-9 w-28" aria-label="포인트" disabled={!canEditProducts} />
                    <Input name="stock" type="number" min={0} defaultValue={p.stock ?? ''} placeholder="무제한" className="h-9 w-28" aria-label="재고" disabled={!canEditProducts} />
                    <label className="flex items-center gap-2 text-[14px]"><input type="checkbox" name="enabled" defaultChecked={p.enabled} disabled={!canEditProducts} className="size-4 accent-[var(--color-accent)]" />판매 중</label>
                    {canEditProducts && <SubmitButton variant="secondary">저장</SubmitButton>}
                  </ActionForm>
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
        <p className="mt-3 text-[13px] text-ink-3">교환소 전체 열기·닫기는 관리자·권한 화면의 기능 스위치(redemption)에서 해요.</p>
      </Card>

      {selected && (
        <SidePanel title="교환 상세" closeHref={tab === 'done' ? `${base}?tab=done` : base}>
          <dl className="grid grid-cols-[96px_1fr] gap-y-3 text-[15px]">
            <dt className="text-ink-3">상품</dt><dd className="font-semibold">{selected.product?.name}</dd>
            <dt className="text-ink-3">포인트</dt><dd>{fmtNumber(selected.cost)}P</dd>
            <dt className="text-ink-3">회원</dt><dd><Link className="text-accent" href={`/${service}/members/${selected.user_id}`}>{selected.user_id}</Link></dd>
            <dt className="text-ink-3">신청</dt><dd>{fmtDateTime(selected.created_at)}</dd>
            <dt className="text-ink-3">상태</dt><dd>{STATUS[selected.status]?.label ?? selected.status}</dd>
            {selected.provider_ref && (<><dt className="text-ink-3">발송 번호</dt><dd>{selected.provider_ref}</dd></>)}
            {holdOf(selected.id) && (<><dt className="text-ink-3">보류 사유</dt><dd>{holdOf(selected.id)?.reason}</dd></>)}
          </dl>
          {canReview && PENDING_REDEMPTION.includes(selected.status as (typeof PENDING_REDEMPTION)[number]) && (
            <ActionForm
              action={reviewRedemption}
              className="mt-8 space-y-4"
              confirm={{ approve: '승인할까요?', reject: '거절하고 포인트를 돌려줄까요?' }}
            >
              <input type="hidden" name="service" value={service} />
              <input type="hidden" name="id" value={selected.id} />
              <Field label="발송 번호 (선택)" hint="직접 보낸 기프티콘의 주문·쿠폰 번호"><Input name="provider_ref" /></Field>
              <Field label="사유" hint="거절·보류할 때는 꼭 적어요"><Input name="reason" /></Field>
              <div className="flex gap-2">
                <SubmitButton intent="approve" size="md">승인</SubmitButton>
                <SubmitButton intent="hold" variant="secondary" size="md">보류</SubmitButton>
                <SubmitButton intent="reject" variant="danger" size="md">거절</SubmitButton>
              </div>
            </ActionForm>
          )}
        </SidePanel>
      )}
    </>
  );
}
