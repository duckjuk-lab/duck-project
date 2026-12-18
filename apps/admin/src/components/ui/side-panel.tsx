import Link from 'next/link';
import type { ReactNode } from 'react';

/** 상세는 오른쪽 패널로 연다. URL 쿼리로 열고 닫아서 새로고침·링크 공유가 된다. */
export function SidePanel({ title, closeHref, children }: { title: string; closeHref: string; children: ReactNode }) {
  return (
    <>
      <Link href={closeHref} aria-label="닫기" className="fixed inset-0 z-30 bg-black/20" scroll={false} />
      <aside className="fixed inset-y-0 right-0 z-40 flex w-full max-w-[520px] flex-col bg-bg shadow-[-8px_0_24px_rgba(0,0,0,0.06)]">
        <header className="flex h-16 shrink-0 items-center justify-between border-b border-line px-6">
          <h2 className="text-[18px] font-bold">{title}</h2>
          <Link href={closeHref} scroll={false} className="rounded-lg px-2 py-1 text-[14px] text-ink-2 hover:bg-surface">닫기</Link>
        </header>
        <div className="flex-1 overflow-y-auto p-6">{children}</div>
      </aside>
    </>
  );
}
