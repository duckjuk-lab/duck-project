import Link from 'next/link';

import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, Empty, PageTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/field';
import { Table, Td, Th } from '@/components/ui/table';
import { PickService } from '@/components/shell/pick-service';
import { must } from '@/lib/action';
import { requireAdmin } from '@/lib/auth';
import { fmtDate } from '@/lib/format';
import { can } from '@/lib/roles';
import type { ServiceId } from '@/lib/services';
import { serviceDb } from '@/lib/supabase/service-db';
import { STATUS_LABEL } from '@/features/members/status';

export default async function MembersPage({ params, searchParams }: { params: Promise<{ service: string }>; searchParams: Promise<{ q?: string }> }) {
  const { service } = await params;
  const { q = '' } = await searchParams;
  const admin = await requireAdmin();
  if (service === 'all') return <><PageTitle title="회원 조회" /><PickService /></>;
  if (!can(admin.role, 'members.view')) return <><PageTitle title="회원 조회" /><Empty>회원 정보는 운영·개발 담당만 볼 수 있어요.</Empty></>;

  const rows = q.trim() ? must(await serviceDb(service as ServiceId).rpc('admin_find_users', { p_query: q })) : [];
  return (
    <>
      <PageTitle title="회원 조회" desc="회원 ID, 이메일 앞부분(3자 이상), 토스 userKey 로 찾아요." />
      <Card>
        <form className="flex gap-2">
          <Input name="q" defaultValue={q} placeholder="예: 3f2a… 또는 name@gmail" autoFocus />
          <Button type="submit">찾기</Button>
        </form>
        <div className="mt-4">
          {!q.trim() ? null : rows.length === 0 ? <Empty>찾는 회원이 없어요.</Empty> : (
            <Table>
              <thead><tr><Th>회원 ID</Th><Th>이메일</Th><Th>상태</Th><Th>가입일</Th></tr></thead>
              <tbody>
                {rows.map((r) => {
                  const st = STATUS_LABEL[r.status] ?? { label: r.status, tone: 'gray' as const };
                  return (
                    <tr key={r.user_id}>
                      <Td><Link prefetch={false} href={`/${service}/members/${r.user_id}`} className="font-mono text-[13px] text-accent hover:underline">{r.user_id}</Link></Td>
                      <Td>{r.email ?? '–'}</Td>
                      <Td><Badge tone={st.tone}>{st.label}</Badge></Td>
                      <Td className="text-ink-2">{fmtDate(r.created_at)}</Td>
                    </tr>
                  );
                })}
              </tbody>
            </Table>
          )}
        </div>
      </Card>
    </>
  );
}
