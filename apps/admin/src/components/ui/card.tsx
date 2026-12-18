import type { ReactNode } from 'react';

import { cn } from '@/lib/cn';

/** 둥근 카드: 그림자 대신 옅은 회색 면 */
export function Card({ children, className, tone = 'surface' }: { children: ReactNode; className?: string; tone?: 'surface' | 'plain' }) {
  return (
    <section className={cn('rounded-[var(--radius-card)] p-6', tone === 'surface' ? 'bg-surface' : 'border border-line bg-bg', className)}>
      {children}
    </section>
  );
}

export function CardTitle({ children, aside }: { children: ReactNode; aside?: ReactNode }) {
  return (
    <div className="mb-4 flex items-center justify-between gap-3">
      <h2 className="text-[17px] font-bold">{children}</h2>
      {aside}
    </div>
  );
}

export function PageTitle({ title, desc, aside }: { title: string; desc?: string; aside?: ReactNode }) {
  return (
    <header className="mb-6 flex flex-wrap items-end justify-between gap-3">
      <div>
        <h1 className="text-[26px] font-bold tracking-tight">{title}</h1>
        {desc && <p className="mt-1 text-[15px] text-ink-2">{desc}</p>}
      </div>
      {aside}
    </header>
  );
}

/** 핵심 숫자를 크게, 전일 대비 증감을 작게 옆에 */
export function Stat({ label, value, delta, hint }: { label: string; value: string; delta?: number | null; hint?: string }) {
  return (
    <div className="rounded-[var(--radius-card)] bg-surface p-5">
      <div className="text-[14px] text-ink-2">{label}</div>
      <div className="mt-2 flex items-baseline gap-2">
        <span className="text-[28px] font-bold tracking-tight">{value}</span>
        {delta != null && delta !== 0 && (
          <span className={cn('text-[13px] font-semibold', delta > 0 ? 'text-up' : 'text-down')}>
            {delta > 0 ? '▲' : '▼'} {Math.abs(delta).toLocaleString('ko-KR')}
          </span>
        )}
      </div>
      {hint && <div className="mt-1 text-[13px] text-ink-3">{hint}</div>}
    </div>
  );
}

export function Empty({ children }: { children: ReactNode }) {
  return <div className="rounded-[var(--radius-control)] bg-bg px-4 py-10 text-center text-[14px] text-ink-3">{children}</div>;
}
