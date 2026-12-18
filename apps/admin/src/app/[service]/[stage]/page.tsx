import { notFound } from 'next/navigation';
import type { ReactNode } from 'react';

import { Badge } from '@/components/ui/badge';
import { Card, CardTitle, Empty, PageTitle } from '@/components/ui/card';
import { PickService } from '@/components/shell/pick-service';
import { ActivityTools, RevisitTools } from '@/features/content/tools';
import { ExchangeTools } from '@/features/exchange/tools';
import { PointsForm } from '@/features/members/points-form';
import { requireAdmin, type Admin } from '@/lib/auth';
import { stageById, type StageId } from '@/lib/journey';
import { can } from '@/lib/roles';
import type { ServiceId } from '@/lib/services';

type Query = Record<string, string | undefined>;
type ToolProps = { service: ServiceId; admin: Admin; query: Query };

/** 단계별 운영 도구. 아직 없는 도구는 언제 생기는지 적어 둔다. */
const TOOLS: Record<StageId, (p: ToolProps) => ReactNode> = {
  acquisition: () => <Later what="유입 링크(UTM) 만들기, 초대 이벤트 설정" when="3단계" />,
  onboarding: () => <Later what="온보딩·튜토리얼 문구, 첫날 보상 설정" when="문구를 서버 설정으로 옮긴 뒤" />,
  activity: (p) => <ActivityTools {...p} />,
  ads: () => <Later what="광고 위치·순서, 1인 하루 시청 한도, 버튼 두 개 나란히 비교" when="광고 설정(ad_placements)이 main 에 합쳐진 뒤" />,
  earn: ({ service, admin }) => (
    <Card>
      <CardTitle>포인트 수동 지급·차감</CardTitle>
      {can(admin.role, 'points.adjust') ? <PointsForm service={service} /> : <Empty>포인트 조정은 운영 담당만 할 수 있어요.</Empty>}
      <p className="mt-3 text-[13px] text-ink-3">적립 정책 값(미션별 포인트)은 서버 보상 함수에 있어요. 설정 화면은 다음 단계예요.</p>
    </Card>
  ),
  exchange: (p) => <ExchangeTools {...p} />,
  revisit: (p) => <RevisitTools {...p} />,
};

export default async function StagePage({ params, searchParams }: { params: Promise<{ service: string; stage: string }>; searchParams: Promise<Query> }) {
  const { service, stage: stageId } = await params;
  const query = await searchParams;
  const stage = stageById(stageId);
  if (!stage) notFound();
  const admin = await requireAdmin();
  const Tools = TOOLS[stage.id];

  return (
    <>
      <PageTitle title={`${stage.no}. ${stage.name}`} desc={stage.desc} />
      <section aria-label="지표" className="grid grid-cols-2 gap-3 md:grid-cols-4">
        {stage.metrics.map((m) => (
          <div key={m} className="rounded-[var(--radius-card)] bg-surface p-5">
            <div className="text-[14px] text-ink-2">{m}</div>
            <div className="mt-2 text-[28px] font-bold text-ink-3">–</div>
          </div>
        ))}
      </section>
      <p className="mt-2 mb-8 flex items-center gap-2 text-[13px] text-ink-3"><Badge tone="orange">준비 중</Badge>앱 이벤트 기록이 정해지면 매일 집계해서 채워요.</p>

      <h2 className="mb-3 text-[13px] font-semibold text-ink-3">운영 도구</h2>
      {service === 'all' ? <PickService /> : <Tools service={service as ServiceId} admin={admin} query={query} />}
    </>
  );
}

function Later({ what, when }: { what: string; when: string }) {
  return (
    <Card>
      <p className="text-[15px] font-semibold">{what}</p>
      <p className="mt-1 text-[14px] text-ink-3">{when}에 만들어요.</p>
    </Card>
  );
}
