import { notFound } from 'next/navigation';
import type { ReactNode } from 'react';

import { ServiceSwitcher } from '@/components/shell/service-switcher';
import { Sidebar } from '@/components/shell/sidebar';
import { canSeeService, requireAdmin } from '@/lib/auth';
import { ROLE_LABEL } from '@/lib/roles';
import { SERVICES } from '@/lib/services';

export default async function ServiceLayout({ children, params }: { children: ReactNode; params: Promise<{ service: string }> }) {
  const { service } = await params;
  const admin = await requireAdmin();
  if (!canSeeService(admin, service)) notFound();
  const options = SERVICES.filter((s) => admin.services.includes(s.id)).map((s) => ({ id: s.id, name: s.name }));

  return (
    <div className="min-h-dvh">
      <header className="sticky top-0 z-20 flex h-16 items-center gap-4 border-b border-line bg-bg/95 px-5 backdrop-blur">
        <span className="shrink-0 whitespace-nowrap text-[17px] font-bold">운영 CMS</span>
        <ServiceSwitcher current={service} options={options} />
        <div className="ml-auto flex shrink-0 items-center gap-3 whitespace-nowrap text-[14px]">
          <span className="hidden text-ink-2 sm:inline">{admin.email}</span>
          <span className="rounded-full bg-surface px-2.5 py-1 text-[12px] font-semibold text-ink-2">{ROLE_LABEL[admin.role]}</span>
          <form action="/auth/signout" method="post">
            <button className="rounded-lg px-2 py-1 text-ink-3 hover:bg-surface">로그아웃</button>
          </form>
        </div>
      </header>
      {/* 모바일: 지표만 읽히면 되므로 메뉴는 접어 둔다 */}
      <details className="border-b border-line lg:hidden">
        <summary className="cursor-pointer px-5 py-3 text-[14px] font-semibold text-ink-2">메뉴</summary>
        <Sidebar service={service} />
      </details>
      <div className="flex">
        <aside className="sticky top-16 hidden h-[calc(100dvh-4rem)] w-[220px] shrink-0 overflow-y-auto border-r border-line lg:block">
          <Sidebar service={service} />
        </aside>
        <main className="min-w-0 flex-1 px-5 py-8 lg:px-10">
          <div className="mx-auto max-w-[1200px]">{children}</div>
        </main>
      </div>
    </div>
  );
}
