import Link from 'next/link';

import { Badge, ServiceDot } from '@/components/ui/badge';
import { Card, CardTitle, PageTitle, Stat } from '@/components/ui/card';
import { Table, Td, Th } from '@/components/ui/table';
import { getOverview, type Overview } from '@/features/overview/data';
import { requireAdmin } from '@/lib/auth';
import { fmtNumber } from '@/lib/format';
import { STAGES } from '@/lib/journey';
import { SERVICES, type ServiceId } from '@/lib/services';

export default async function JourneyOverview({ params }: { params: Promise<{ service: string }> }) {
  const { service } = await params;
  const admin = await requireAdmin();
  const ids: ServiceId[] = service === 'all' ? admin.services : [service as ServiceId];
  const rows = await Promise.all(ids.map(async (id) => ({ id, o: await getOverview(id) })));
  const sum = rows.reduce<Overview>(
    (a, { o }) => ({
      totalUsers: a.totalUsers + o.totalUsers,
      signupsToday: a.signupsToday + o.signupsToday,
      signupsYesterday: a.signupsYesterday + o.signupsYesterday,
      pendingRedemptions: a.pendingRedemptions + o.pendingRedemptions,
      openInquiries: a.openInquiries + o.openInquiries,
    }),
    { totalUsers: 0, signupsToday: 0, signupsYesterday: 0, pendingRedemptions: 0, openInquiries: 0 },
  );

  return (
    <>
      <PageTitle title="여정 한눈에" desc={service === 'all' ? '맡은 서비스를 모두 합친 숫자예요.' : '가입부터 재방문까지 한 줄로 봐요.'} />

      <div className="grid grid-cols-2 gap-3 md:grid-cols-4">
        <Stat label="회원" value={fmtNumber(sum.totalUsers)} hint="탈퇴 제외" />
        <Stat label="오늘 가입" value={fmtNumber(sum.signupsToday)} delta={sum.signupsToday - sum.signupsYesterday} hint={`어제 ${fmtNumber(sum.signupsYesterday)}`} />
        <Stat label="교환 검토 대기" value={fmtNumber(sum.pendingRedemptions)} />
        <Stat label="미답변 문의" value={fmtNumber(sum.openInquiries)} />
      </div>

      <Card className="mt-6">
        <CardTitle aside={<Badge tone="orange">이벤트 기록 뒤 채워져요</Badge>}>사용자 여정</CardTitle>
        <ol className="grid grid-cols-2 gap-2 md:grid-cols-4 xl:grid-cols-7">
          {STAGES.map((s) => (
            <li key={s.id}>
              <Link href={`/${service}/${s.id}`} className="block h-full rounded-[var(--radius-control)] bg-bg p-4 transition-colors hover:bg-accent-soft">
                <div className="text-[12px] font-semibold text-ink-3">{s.no}단계</div>
                <div className="mt-0.5 text-[16px] font-bold">{s.name}</div>
                <div className="mt-3 text-[22px] font-bold text-ink-3">–</div>
                <div className="text-[12px] text-ink-3">다음 단계로 –%</div>
              </Link>
            </li>
          ))}
        </ol>
        <p className="mt-3 text-[13px] text-ink-3">단계별 사용자 수와 전환율은 앱 이벤트 기록(버튼·광고 이벤트 이름 규칙)이 정해지면 매일 집계해 보여 줘요.</p>
      </Card>

      {service === 'all' && (
        <Card className="mt-6">
          <CardTitle>서비스별 비교</CardTitle>
          <Table>
            <thead>
              <tr>
                <Th>서비스</Th>
                <Th className="text-right">회원</Th>
                <Th className="text-right">오늘 가입</Th>
                {STAGES.map((s) => <Th key={s.id} className="text-right">{s.name}</Th>)}
              </tr>
            </thead>
            <tbody>
              {rows.map(({ id, o }) => {
                const svc = SERVICES.find((s) => s.id === id)!;
                return (
                  <tr key={id}>
                    <Td><span className="flex items-center gap-2 font-semibold"><ServiceDot color={svc.dot} />{svc.name}</span></Td>
                    <Td className="text-right">{fmtNumber(o.totalUsers)}</Td>
                    <Td className="text-right">{fmtNumber(o.signupsToday)}</Td>
                    {STAGES.map((s) => <Td key={s.id} className="text-right text-ink-3">–</Td>)}
                  </tr>
                );
              })}
            </tbody>
          </Table>
        </Card>
      )}

      <Card className="mt-6">
        <CardTitle>오늘 처리할 일</CardTitle>
        <ul className="divide-y divide-line rounded-[var(--radius-control)] bg-bg">
          {rows.flatMap(({ id, o }) => {
            const svc = SERVICES.find((s) => s.id === id)!;
            return [
              { href: `/${id}/exchange`, label: '교환 검토 대기', n: o.pendingRedemptions },
              { href: `/${id}/support`, label: '미답변 문의', n: o.openInquiries },
            ].map((t) => (
              <li key={t.href}>
                <Link href={t.href} className="flex items-center gap-3 px-4 py-3.5 hover:bg-surface">
                  <ServiceDot color={svc.dot} />
                  <span className="text-[15px]">{t.label}</span>
                  {ids.length > 1 && <span className="text-[13px] text-ink-3">{svc.name}</span>}
                  <span className={`ml-auto text-[15px] font-bold ${t.n > 0 ? 'text-accent' : 'text-ink-3'}`}>{fmtNumber(t.n)}건</span>
                </Link>
              </li>
            ));
          })}
          <li className="flex items-center gap-3 px-4 py-3.5 text-[15px] text-ink-3">
            예약된 푸시 <span className="ml-auto text-[13px]">푸시 연동 뒤</span>
          </li>
        </ul>
      </Card>
    </>
  );
}
