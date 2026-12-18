import { Badge } from '@/components/ui/badge';
import { fmtDateTime } from '@/lib/format';

import type { TimelineItem } from './data';

const TONE = { 가입: 'blue', 적립: 'green', 사용: 'gray', 교환: 'orange', 문의: 'blue', 운영: 'red' } as const;

/** 한 회원의 여정을 시간순으로 (최근 것이 위) */
export function Timeline({ items, limit }: { items: TimelineItem[]; limit?: number }) {
  const shown = limit ? items.slice(0, limit) : items;
  return (
    <ol className="space-y-0">
      {shown.map((t, i) => (
        <li key={i} className="flex gap-3 border-b border-line py-2.5 text-[14px] last:border-b-0">
          <span className="w-[92px] shrink-0 text-ink-3">{fmtDateTime(t.at)}</span>
          <Badge tone={TONE[t.kind]}>{t.kind}</Badge>
          <span className="min-w-0 flex-1">{t.text}</span>
        </li>
      ))}
    </ol>
  );
}
