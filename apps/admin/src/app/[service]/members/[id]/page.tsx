import { notFound } from 'next/navigation';

import { ActionForm, SubmitButton } from '@/components/ui/action-form';
import { Badge } from '@/components/ui/badge';
import { Card, CardTitle, Empty, PageTitle, Stat } from '@/components/ui/card';
import { Field, Input } from '@/components/ui/field';
import { PickService } from '@/components/shell/pick-service';
import { setMemberStatus } from '@/features/members/actions';
import { getMember } from '@/features/members/data';
import { PointsForm } from '@/features/members/points-form';
import { STATUS_LABEL } from '@/features/members/status';
import { Timeline } from '@/features/members/timeline';
import { requireAdmin } from '@/lib/auth';
import { fmtDate, fmtNumber } from '@/lib/format';
import { can } from '@/lib/roles';
import type { ServiceId } from '@/lib/services';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export default async function MemberPage({ params }: { params: Promise<{ service: string; id: string }> }) {
  const { service, id } = await params;
  const admin = await requireAdmin();
  if (service === 'all') return <><PageTitle title="회원 상세" /><PickService /></>;
  if (!can(admin.role, 'members.view')) return <><PageTitle title="회원 상세" /><Empty>회원 정보는 운영·개발 담당만 볼 수 있어요.</Empty></>;
  if (!UUID.test(id)) notFound();
  const m = await getMember(service as ServiceId, id);
  if (!m) notFound();
  const st = STATUS_LABEL[m.user.status] ?? { label: m.user.status, tone: 'gray' as const };

  return (
    <>
      <PageTitle title={m.email ?? '회원 상세'} desc={`회원 ID ${m.user.id} · ${fmtDate(m.user.created_at)} 가입`} aside={<Badge tone={st.tone}>{st.label}</Badge>} />
      <div className="grid grid-cols-2 gap-3 md:grid-cols-4">
        <Stat label="교환 포인트" value={`${fmtNumber(m.point)}P`} />
        <Stat label="먹이" value={fmtNumber(m.care)} />
        <Stat label="교환" value={`${m.timeline.filter((t) => t.kind === '교환').length}건`} />
        <Stat label="문의" value={`${m.timeline.filter((t) => t.kind === '문의').length}건`} />
      </div>
      <div className="mt-6 grid gap-6 xl:grid-cols-[1fr_400px]">
        <Card>
          <CardTitle>여정</CardTitle>
          <div className="rounded-[var(--radius-control)] bg-bg px-4"><Timeline items={m.timeline} /></div>
          <p className="mt-3 text-[13px] text-ink-3">활동·광고 시청 기록은 앱 이벤트 기록(2단계) 뒤에 더해져요. 지금은 포인트 원장·교환·문의·운영 기록을 보여 줘요.</p>
        </Card>
        <div className="space-y-6">
          {can(admin.role, 'points.adjust') && (
            <Card><CardTitle>포인트 지급·차감</CardTitle><PointsForm service={service} userId={m.user.id} /></Card>
          )}
          {can(admin.role, 'members.sanction') && m.user.status !== 'withdrawn' && (
            <Card>
              <CardTitle>이용 제한</CardTitle>
              <ActionForm action={setMemberStatus} className="space-y-3" confirm={{ suspend: '이 회원의 이용을 막을까요?', unsuspend: '이용 제한을 풀까요?' }}>
                <input type="hidden" name="service" value={service} />
                <input type="hidden" name="id" value={m.user.id} />
                <Field label="사유"><Input name="reason" required minLength={2} placeholder="예: 광고 보상 반복 악용" /></Field>
                {m.user.status === 'active'
                  ? <SubmitButton intent="suspend" variant="danger" size="md">이용 막기</SubmitButton>
                  : <SubmitButton intent="unsuspend" variant="secondary" size="md">제한 풀기</SubmitButton>}
              </ActionForm>
              <p className="mt-3 text-[12px] text-ink-3">지금은 상태만 바뀌고, 서버 함수(보상·교환)가 이 상태를 막는 건 다음 작업이에요. 탈퇴 처리도 다음 단계예요.</p>
            </Card>
          )}
        </div>
      </div>
    </>
  );
}
