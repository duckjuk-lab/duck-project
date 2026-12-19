import { useEffect, useState, type ReactNode } from 'react';

export const phone = { width: 390, height: 844 };

/** 폰 브라우저에서는 화면 전체로, PC 에서는 가운데 폰 크기 틀 안에 그린다 */
export function useIsWide() {
  const query = '(min-width: 600px)';
  const [wide, setWide] = useState(() => window.matchMedia(query).matches);
  useEffect(() => {
    const m = window.matchMedia(query);
    const on = () => setWide(m.matches);
    m.addEventListener('change', on);
    return () => m.removeEventListener('change', on);
  }, []);
  return wide;
}

export function PhoneFrame({ children }: { children: ReactNode }) {
  const wide = useIsWide();
  if (!wide) return <div style={{ flex: 1, minWidth: 0, display: 'flex', minHeight: '100dvh' }}>{children}</div>;
  const height = Math.min(phone.height, window.innerHeight - 48);
  return (
    <div style={{ flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center', minHeight: '100vh' }}>
      <div style={{ width: phone.width, height, display: 'flex', borderRadius: 36, overflow: 'hidden', background: '#fff', boxShadow: '0 12px 48px rgba(0,0,0,0.18), 0 0 0 10px #1c1c1e' }}>{children}</div>
    </div>
  );
}
