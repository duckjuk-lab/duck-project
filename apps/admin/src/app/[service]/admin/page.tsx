import { ActionForm, SubmitButton } from '@/components/ui/action-form';
import { Badge } from '@/components/ui/badge';
import { Card, CardTitle, Empty, PageTitle } from '@/components/ui/card';
import { Field, Input, Select } from '@/components/ui/field';
import { Table, Td, Th } from '@/components/ui/table';
import { PickService } from '@/components/shell/pick-service';
import { removeMember, saveMember, toggleFlag } from '@/features/admin/actions';
import { must } from '@/lib/action';
import { requireAdmin } from '@/lib/auth';
import { fmtDateTime } from '@/lib/format';
import { can, isRole, ROLE_LABEL } from '@/lib/roles';
import { SERVICES, type ServiceId } from '@/lib/services';
import { controlDb, serviceDb } from '@/lib/supabase/service-db';

const FLAG_LABEL: Record<string, string> = { rewards: '미션 보상 지급', redemption: '교환소 열기', offerwall: '오퍼월', roulette: '룰렛', steps: '걸음 수' };
// all 은 기본값, toss·app 은 그 채널만 덮어쓴다
const CHANNEL_LABEL: Record<string, string> = { all: '모든 채널(기본)', toss: '토스 미니앱', app: '독립 앱' };

export default async function AdminPage({ params }: { params: Promise<{ service: string }> }) {
  const { service } = await params;
  const admin = await requireAdmin();
  if (service === 'all') return <><PageTitle title="관리자·권한" /><PickService /></>;
  const db = controlDb();
  const [members, flags, logs] = await Promise.all([
    db.from('admin_members').select('user_id, email, role, services, created_at').order('created_at').then(must),
    serviceDb(service as ServiceId).from('feature_flags').select('key, channel, enabled, updated_at').order('key').order('channel').then(must),
    can(admin.role, 'audit.view')
      ? db.from('admin_audit').select('id, admin_id, service, action, target_table, target_id, reason, created_at').order('created_at', { ascending: false }).limit(100).then(must)
      : Promise.resolve([]),
  ]);
  const emailOf = (id: string) => members.find((m) => m.user_id === id)?.email ?? id.slice(0, 8);
  const manage = can(admin.role, 'admins.manage');

  return (
    <>
      <PageTitle title="관리자·권한" desc="운영자 역할과 서비스별 접근 권한, 누가 언제 무엇을 바꿨는지" />

      <Card>
        <CardTitle>운영자</CardTitle>
        <Table>
          <thead><tr><Th>이메일</Th><Th>역할</Th><Th>서비스</Th><Th>추가한 때</Th>{manage && <Th />}</tr></thead>
          <tbody>
            {members.map((m) => (
              <tr key={m.user_id}>
                <Td className="font-semibold">{m.email}{m.user_id === admin.userId && <span className="ml-1.5"><Badge tone="blue">나</Badge></span>}</Td>
                <Td>{isRole(m.role) ? ROLE_LABEL[m.role] : m.role}</Td>
                <Td className="text-ink-2">{m.services.map((s) => SERVICES.find((x) => x.id === s)?.name ?? s).join(', ')}</Td>
                <Td className="text-ink-2">{fmtDateTime(m.created_at)}</Td>
                {manage && (
                  <Td className="text-right">
                    {m.user_id !== admin.userId && (
                      <ActionForm action={removeMember} confirm={`${m.email} 을 운영자에서 뺄까요?`}>
                        <input type="hidden" name="service" value={service} />
                        <input type="hidden" name="user_id" value={m.user_id} />
                        <SubmitButton variant="danger">빼기</SubmitButton>
                      </ActionForm>
                    )}
                  </Td>
                )}
              </tr>
            ))}
          </tbody>
        </Table>
        {manage && (
          <ActionForm action={saveMember} resetOnSuccess className="mt-4 rounded-[var(--radius-control)] bg-bg p-4">
            <input type="hidden" name="service" value={service} />
            <div className="grid items-end gap-3 md:grid-cols-[1fr_160px_auto_auto]">
              <Field label="이메일" hint="CMS 에 한 번 로그인한 계정만 추가할 수 있어요"><Input name="email" type="email" required /></Field>
              <Field label="역할"><Select name="role" defaultValue="ops">{Object.entries(ROLE_LABEL).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</Select></Field>
              <div className="flex h-11 items-center gap-3">
                {SERVICES.map((s) => <label key={s.id} className="flex items-center gap-1.5 text-[14px]"><input type="checkbox" name={`svc_${s.id}`} defaultChecked className="size-4" />{s.name}</label>)}
              </div>
              <SubmitButton size="md">추가·변경</SubmitButton>
            </div>
          </ActionForm>
        )}
        <p className="mt-3 text-[13px] text-ink-3">대표: 전부 · 운영: 회원·CS·교환·포인트·퀴즈·룰렛 · 마케팅: 공지 · 개발: 기능 스위치·감사 로그 · 보기만: 화면 보기</p>
      </Card>

      <Card className="mt-6">
        <CardTitle>기능 스위치</CardTitle>
        <Table>
          <thead><tr><Th>스위치</Th><Th>채널</Th><Th>상태</Th><Th>바뀐 때</Th><Th /></tr></thead>
          <tbody>
            {flags.map((f) => (
              <tr key={`${f.key}:${f.channel}`}>
                <Td><div className="font-semibold">{FLAG_LABEL[f.key] ?? f.key}</div><div className="font-mono text-[12px] text-ink-3">{f.key}</div></Td>
                <Td className="text-ink-2">{CHANNEL_LABEL[f.channel] ?? f.channel}</Td>
                <Td><Badge tone={f.enabled ? 'green' : 'gray'}>{f.enabled ? '켜짐' : '꺼짐'}</Badge></Td>
                <Td className="text-ink-2">{fmtDateTime(f.updated_at)}</Td>
                <Td className="text-right">
                  {can(admin.role, 'flags.edit') && (
                    <ActionForm action={toggleFlag} confirm={`${CHANNEL_LABEL[f.channel] ?? f.channel}의 ${FLAG_LABEL[f.key] ?? f.key}를 ${f.enabled ? '끌까요' : '켤까요'}?`}>
                      <input type="hidden" name="service" value={service} />
                      <input type="hidden" name="key" value={f.key} />
                      <input type="hidden" name="channel" value={f.channel} />
                      <SubmitButton intent={f.enabled ? 'off' : 'on'} variant={f.enabled ? 'danger' : 'primary'}>{f.enabled ? '끄기' : '켜기'}</SubmitButton>
                    </ActionForm>
                  )}
                </Td>
              </tr>
            ))}
          </tbody>
        </Table>
        <p className="mt-3 text-[13px] text-ink-3">채널 줄이 따로 있으면 그 채널에서는 모든 채널(기본) 값 대신 그 줄을 따라요.</p>
      </Card>

      {can(admin.role, 'audit.view') && (
        <Card className="mt-6">
          <CardTitle>감사 로그</CardTitle>
          {logs.length === 0 ? <Empty>아직 기록이 없어요.</Empty> : (
            <Table>
              <thead><tr><Th>때</Th><Th>누가</Th><Th>무엇을</Th><Th>대상</Th><Th>사유</Th></tr></thead>
              <tbody>
                {logs.map((l) => (
                  <tr key={l.id}>
                    <Td className="whitespace-nowrap text-ink-2">{fmtDateTime(l.created_at)}</Td>
                    <Td>{emailOf(l.admin_id)}</Td>
                    <Td className="font-mono text-[13px]">{l.action}</Td>
                    <Td className="text-[13px] text-ink-2">{l.target_table}{l.target_id ? ` · ${l.target_id.slice(0, 12)}` : ''}</Td>
                    <Td className="text-ink-2">{l.reason ?? ''}</Td>
                  </tr>
                ))}
              </tbody>
            </Table>
          )}
        </Card>
      )}
    </>
  );
}
