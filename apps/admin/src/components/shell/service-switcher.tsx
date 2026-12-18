'use client';

import { usePathname, useRouter } from 'next/navigation';

import { Select } from '@/components/ui/field';

/** 상단 서비스 선택: 주소의 첫 칸(/dukbune/...)만 바꾸고 같은 메뉴에 머문다 */
export function ServiceSwitcher({ current, options }: { current: string; options: { id: string; name: string }[] }) {
  const router = useRouter();
  const path = usePathname();
  return (
    <Select
      aria-label="서비스"
      className="h-10 w-[160px] font-semibold"
      value={current}
      onChange={(e) => {
        const rest = path.split('/').slice(2).join('/');
        router.push(`/${e.target.value}${rest ? `/${rest}` : ''}`);
      }}
    >
      {options.length > 1 && <option value="all">전체</option>}
      {options.map((o) => <option key={o.id} value={o.id}>{o.name}</option>)}
    </Select>
  );
}
