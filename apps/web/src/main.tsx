import { StrictMode, type ReactNode } from 'react';
import { createRoot } from 'react-dom/client';
import './fonts.css';

const root = createRoot(document.getElementById('root')!);
const show = (app: ReactNode) => root.render(<StrictMode>{app}</StrictMode>);

/**
 * 한 코드로 두 사이트를 만든다 (docs/web-demo.md).
 * - 화면 모음(기본): 예시 데이터만. 서버 코드·주소가 빌드에 들어가지 않는다
 * - 테스트 사이트: 빌드할 때 VITE_SUPABASE_URL 이 있으면 개발 DB 에 붙는다 (tool/deploy_rn_test.sh)
 */
if (import.meta.env.VITE_SUPABASE_URL) {
  void import('./live/LiveApp').then(({ LiveApp }) => show(<LiveApp />));
} else {
  void import('./App').then(({ App }) => show(<App />));
}
