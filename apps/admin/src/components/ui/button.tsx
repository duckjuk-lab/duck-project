import Link from 'next/link';
import type { ButtonHTMLAttributes, ReactNode } from 'react';

import { cn } from '@/lib/cn';

type Variant = 'primary' | 'secondary' | 'danger' | 'ghost';
type Size = 'md' | 'sm';

const base = 'inline-flex items-center justify-center gap-1.5 rounded-[var(--radius-control)] font-semibold transition-colors disabled:cursor-not-allowed disabled:opacity-40 whitespace-nowrap';
const variants: Record<Variant, string> = {
  primary: 'bg-accent text-white hover:bg-[#1b64da]',
  secondary: 'bg-surface-strong text-ink hover:bg-[#dfe2e6]',
  danger: 'bg-danger-soft text-danger hover:bg-[#ffdfe1]',
  ghost: 'text-ink-2 hover:bg-surface',
};
const sizes: Record<Size, string> = { md: 'h-11 px-4 text-[15px]', sm: 'h-8 px-3 text-[13px]' };

export function buttonClass(variant: Variant = 'primary', size: Size = 'md', className?: string) {
  return cn(base, variants[variant], sizes[size], className);
}

export function Button({
  variant = 'primary', size = 'md', className, ...rest
}: ButtonHTMLAttributes<HTMLButtonElement> & { variant?: Variant; size?: Size }) {
  return <button className={buttonClass(variant, size, className)} {...rest} />;
}

export function LinkButton({ href, children, variant = 'secondary', size = 'sm' }: { href: string; children: ReactNode; variant?: Variant; size?: Size }) {
  return <Link href={href} className={buttonClass(variant, size)}>{children}</Link>;
}
