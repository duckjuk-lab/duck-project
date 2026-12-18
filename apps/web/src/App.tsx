import { useEffect, useState } from 'react';
import { Gallery } from './Gallery';
import { PhoneFrame, useIsWide } from './PhoneFrame';
import { PreviewApp } from './PreviewApp';
import { allScenarios, defaultScenario } from './scenarios';

/**
 * 주소
 * - #/            앱 처음부터 (온보딩 마친 회원, 토스 채널)
 * - #/gallery     화면 모음
 * - #/gallery/<칸 id>  그 칸을 앱처럼 연다 (주소를 공유하면 그 화면부터)
 */
function useHash() {
  const [hash, setHash] = useState(() => window.location.hash || '#/');
  useEffect(() => {
    const on = () => setHash(window.location.hash || '#/');
    window.addEventListener('hashchange', on);
    return () => window.removeEventListener('hashchange', on);
  }, []);
  return hash;
}

export function App() {
  const hash = useHash();
  if (hash === '#/gallery') return <Gallery />;
  const id = hash.startsWith('#/gallery/') ? hash.slice('#/gallery/'.length) : null;
  const scenario = id ? allScenarios.find((s) => s.id === id) : defaultScenario;
  if (!scenario) return <Gallery />;
  return (
    <>
      <PhoneFrame>
        {/* key: 다른 칸을 열면 처음 상태로 새로 만든다 */}
        <PreviewApp key={hash} scenario={scenario} />
      </PhoneFrame>
      <GalleryButton />
    </>
  );
}

function GalleryButton() {
  const wide = useIsWide();
  return (
    <a
      href="#/gallery"
      style={
        wide
          ? { position: 'fixed', right: 24, bottom: 24, padding: '10px 16px', background: '#fff', borderRadius: 999, boxShadow: '0 2px 10px rgba(0,0,0,0.15)', textDecoration: 'none', color: '#222', fontWeight: 600, fontSize: 14 }
          : { position: 'fixed', right: 0, top: '45%', padding: '10px 6px', background: 'rgba(34,34,34,0.55)', borderRadius: '10px 0 0 10px', textDecoration: 'none', color: '#fff', fontSize: 14 }
      }
    >
      {wide ? '화면 모음' : '‹'}
    </a>
  );
}
