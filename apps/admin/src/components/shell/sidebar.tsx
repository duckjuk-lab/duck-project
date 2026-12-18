'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';

import { cn } from '@/lib/cn';
import { COMMON_TOOLS, STAGES } from '@/lib/journey';

export function Sidebar({ service }: { service: string }) {
  const path = usePathname();
  const item = (href: string, label: string, prefix?: string) => {
    const active = href === `/${service}` ? path === href : path.startsWith(href);
    return (
      <Link
        key={href}
        href={href}
        className={cn(
          'flex h-10 items-center gap-2 rounded-[10px] px-3 text-[15px] transition-colors',
          active ? 'bg-accent-soft font-semibold text-accent' : 'text-ink-2 hover:bg-surface',
        )}
      >
        {prefix && <span className={cn('w-4 text-[13px] tabular-nums', active ? 'text-accent' : 'text-ink-3')}>{prefix}</span>}
        {label}
      </Link>
    );
  };
  return (
    <nav className="flex flex-col gap-0.5 p-3">
      {item(`/${service}`, '여정 한눈에')}
      <div className="mt-4 mb-1 px-3 text-[12px] font-semibold text-ink-3">사용자 여정</div>
      {STAGES.map((s) => item(`/${service}/${s.id}`, s.name, String(s.no)))}
      <div className="mt-4 mb-1 px-3 text-[12px] font-semibold text-ink-3">공통 도구</div>
      {COMMON_TOOLS.map((t) => item(`/${service}/${t.path}`, t.name))}
    </nav>
  );
}
