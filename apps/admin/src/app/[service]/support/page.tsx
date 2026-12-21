import Link from 'next/link';

import { ActionForm, SubmitButton } from '@/components/ui/action-form';
import { Badge } from '@/components/ui/badge';
import { Card, CardTitle, Empty, PageTitle } from '@/components/ui/card';
import { Textarea } from '@/components/ui/field';
import { Table, Td, Th } from '@/components/ui/table';
import { PickService } from '@/components/shell/pick-service';
import { getMember } from '@/features/members/data';
import { Timeline } from '@/features/members/timeline';
import { answerInquiry } from '@/features/support/actions';
import { maybe, must } from '@/lib/action';
import { requireAdmin } from '@/lib/auth';
import { fmtDateTime, fmtNumber, shortId } from '@/lib/format';
import { can } from '@/lib/roles';
import type { ServiceId } from '@/lib/services';
import { serviceDb } from '@/lib/supabase/service-db';

const KIND: Record<string, string> = { points: '포인트', exchange: '교환', station: '충전소', account: '계정', etc: '기타' };

export default async function SupportPage({ params, searchParams }: { params: Promise<{ service: string }>; searchParams: Promise<{ tab?: string; q?: string }> }) {
  const { service } = await params;
  const query = await searchParams;
  const admin = await requireAdmin();
  if (service === 'all') return <><PageTitle title="고객센터" /><PickService /></>;
  if (!can(admin.role, 'members.view')) return <><PageTitle title="고객센터" /><Empty>문의는 운영·개발 담당만 볼 수 있어요.</Empty></>;

  const db = serviceDb(service as ServiceId);
  const tab = query.tab === 'answered' ? 'answered' : 'open';
  const base = `/${service}/support`;
  const rows = must(
    await db.from('support_inquiries').select('id, user_id, kind, body, status, answer, answered_at, created_at')
      .eq('status', tab).order('created_at', { ascending: tab === 'open' }).limit(100),
  );
  const selected = query.q ? rows.find((r) => String(r.id) === query.q) ?? (/^\d+$/.test(query.q) ? maybe(await db.from('support_inquiries').select('id, user_id, kind, body, status, answer, answered_at, created_at').eq('id', Number(query.q)).maybeSingle()) : null) : null;
  const member = selected ? await getMember(service as ServiceId, selected.user_id) : null;
  const tabLink = (t: string, label: string) => (
    <Link href={t === 'open' ? base : `${base}?tab=${t}`} className={tab === t ? 'rounded-lg bg-surface-strong px-3 py-1.5' : 'px-3 py-1.5 text-ink-3'}>{label}</Link>
  );

  return (
    <>
      <PageTitle title="고객센터" desc="1:1 문의에 답해요. 문의를 열면 그 회원의 여정이 옆에 보여요. 답변 목표는 영업일 2일 안이에요." />
      <div className={selected ? 'grid gap-6 xl:grid-cols-[1fr_440px]' : ''}>
        <Card>
          <CardTitle aside={<div className="flex gap-1 rounded-[10px] bg-bg p-1 text-[13px] font-semibold">{tabLink('open', '미답변')}{tabLink('answered', '답변함')}</div>}>문의</CardTitle>
          {rows.length === 0 ? <Empty>{tab === 'open' ? '미답변 문의가 없어요.' : '답변한 문의가 없어요.'}</Empty> : (
            <Table>
              <thead><tr><Th>받은 때</Th><Th>종류</Th><Th>내용</Th><Th>회원</Th></tr></thead>
              <tbody>
                {rows.map((r) => (
                  <tr key={r.id} className={selected?.id === r.id ? 'bg-accent-soft' : ''}>
                    <Td className="whitespace-nowrap text-ink-2">{fmtDateTime(r.created_at)}</Td>
                    <Td><Badge>{KIND[r.kind] ?? r.kind}</Badge></Td>
                    <Td><Link prefetch={false} href={`${base}?${tab === 'answered' ? 'tab=answered&' : ''}q=${r.id}`} className="line-clamp-1 hover:text-accent">{r.body}</Link></Td>
                    <Td className="text-ink-3">{shortId(r.user_id)}</Td>
                  </tr>
                ))}
              </tbody>
            </Table>
          )}
        </Card>

        {selected && (
          <div className="space-y-6">
            <Card tone="plain">
              <CardTitle aside={<Link href={tab === 'answered' ? `${base}?tab=answered` : base} className="text-[13px] text-ink-3">닫기</Link>}>문의 #{selected.id}</CardTitle>
              <p className="whitespace-pre-wrap text-[15px] leading-relaxed">{selected.body}</p>
              <p className="mt-2 text-[13px] text-ink-3">{KIND[selected.kind]} · {fmtDateTime(selected.created_at)}</p>
              {selected.answer && <p className="mt-4 rounded-[var(--radius-control)] bg-surface p-4 text-[14px] whitespace-pre-wrap">{selected.answer}<span className="mt-2 block text-[12px] text-ink-3">{fmtDateTime(selected.answered_at)} 답변</span></p>}
              {can(admin.role, 'support.answer') && (
                <ActionForm action={answerInquiry} className="mt-4 space-y-3" confirm={selected.status === 'open' ? '이 답변을 보낼까요?' : '답변을 고칠까요?'}>
                  <input type="hidden" name="service" value={service} />
                  <input type="hidden" name="id" value={selected.id} />
                  <Textarea name="answer" defaultValue={selected.answer ?? ''} placeholder="안녕하세요, 덕분에예요. …" maxLength={2000} />
                  <SubmitButton size="md">{selected.status === 'open' ? '답변 보내기' : '답변 고치기'}</SubmitButton>
                </ActionForm>
              )}
            </Card>
            {member && (
              <Card>
                <CardTitle aside={<Link href={`/${service}/members/${member.user.id}`} className="text-[13px] font-semibold text-accent">회원 상세</Link>}>회원 여정</CardTitle>
                <p className="mb-3 text-[14px] text-ink-2">{member.email ?? '이메일 없음'} · 포인트 {fmtNumber(member.point)}P · {member.user.status === 'active' ? '정상' : member.user.status}</p>
                <Timeline items={member.timeline} limit={15} />
              </Card>
            )}
          </div>
        )}
      </div>
    </>
  );
}
