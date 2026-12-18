import type { ReactNode } from 'react';

import { cn } from '@/lib/cn';

type Tone = 'gray' | 'blue' | 'green' | 'orange' | 'red';
const tones: Record<Tone, string> = {
  gray: 'bg-surface-strong text-ink-2',
  blue: 'bg-accent-soft text-accent',
  green: 'bg-ok-soft text-ok',
  orange: 'bg-warn-soft text-warn',
  red: 'bg-danger-soft text-danger',
};

export function Badge({ tone = 'gray', children }: { tone?: Tone; children: ReactNode }) {
  return <span className={cn('inline-flex h-6 items-center rounded-full px-2.5 text-[12px] font-semibold', tones[tone])}>{children}</span>;
}

export function ServiceDot({ color }: { color: string }) {
  return <span aria-hidden className="inline-block size-2 shrink-0 rounded-full" style={{ background: color }} />;
}
