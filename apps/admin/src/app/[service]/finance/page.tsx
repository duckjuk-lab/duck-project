import { Card, PageTitle } from '@/components/ui/card';

export default function FinancePage() {
  return (
    <>
      <PageTitle title="매출·비용" desc="서비스별·월별 광고 수익, 지급 비용, 서버비, 순이익" />
      <Card>
        <p className="text-[15px] font-semibold">3단계에 만들어요.</p>
        <p className="mt-1 text-[14px] text-ink-2">광고 수익은 처음엔 월별로 직접 넣고, 나중에 광고 네트워크 리포트를 연결해요. 지급 비용은 포인트 원장과 교환 기록에서 계산해요.</p>
      </Card>
    </>
  );
}
