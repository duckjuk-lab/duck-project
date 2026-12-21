import { useEffect, useRef, useState } from 'react';
import { colors } from '@dukbune/ui';
import { PreviewApp } from './PreviewApp';
import { phone } from './PhoneFrame';
import { mainCount, sections, type Scenario } from './scenarios';

/** 화면 모음: 모든 화면과 평소엔 보기 어려운 상태를 작게 모아 보여 준다. 누르면 그 화면이 앱처럼 열린다. Flutter: app/gallery.dart */
export function Gallery() {
  return (
    <div style={{ flex: 1, background: colors.bg, color: colors.ink, letterSpacing: '-0.02em', height: '100%', overflowY: 'auto' }}>
      <header style={{ padding: '32px 24px 8px' }}>
        <h1 style={{ fontSize: 26, fontWeight: 800, margin: 0 }}>덕분에 화면 모음</h1>
        <p style={{ margin: '6px 0 0', color: colors.sub, fontSize: 15 }}>{`화면 ${mainCount}개 · 예시 데이터 · 미리보기를 누르면 실제 앱처럼 열려요`}</p>
      </header>
      {sections.map((section) => (
        <section key={section.title} style={{ padding: '32px 24px 0' }}>
          <h2 style={{ fontSize: 21, fontWeight: 800, margin: 0 }}>{section.title}</h2>
          {section.description ? <p style={{ margin: 0, color: colors.sub, fontSize: 14 }}>{section.description}</p> : null}
          <div style={{ marginTop: 12, display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(150px, 1fr))', gap: '24px 20px' }}>
            {section.items.map((s) => (
              <Tile key={s.id} scenario={s} />
            ))}
          </div>
        </section>
      ))}
      <div style={{ height: 60 }} />
    </div>
  );
}

const oneLine = { whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' } as const;

function Tile({ scenario }: { scenario: Scenario }) {
  const box = useRef<HTMLDivElement>(null);
  /** 보이는 칸만 앱을 띄운다 (화면이 60개 가까이라 한꺼번에 돌리면 무겁다) */
  const [seen, setSeen] = useState(false);
  const [width, setWidth] = useState(0);
  useEffect(() => {
    const el = box.current;
    if (!el) return;
    const size = new ResizeObserver(() => setWidth(el.clientWidth));
    const view = new IntersectionObserver((e) => e.some((x) => x.isIntersecting) && setSeen(true), { rootMargin: '400px' });
    size.observe(el);
    view.observe(el);
    return () => {
      size.disconnect();
      view.disconnect();
    };
  }, []);
  return (
    <a href={`#/gallery/${scenario.id}`} aria-label={`${scenario.title} 크게 보기`} data-testid={`gallery-${scenario.id}`} style={{ textDecoration: 'none', color: 'inherit', minWidth: 0 }}>
      <div ref={box} style={{ aspectRatio: `${phone.width} / ${phone.height}`, overflow: 'hidden', borderRadius: 18, border: `1px solid ${colors.line}`, background: colors.surface }}>
        {seen && width > 0 ? (
          <div style={{ width: phone.width, height: phone.height, transform: `scale(${width / phone.width})`, transformOrigin: 'top left', pointerEvents: 'none', display: 'flex' }} aria-hidden>
            <PreviewApp scenario={scenario} />
          </div>
        ) : null}
      </div>
      <div style={{ fontSize: 15, fontWeight: 700, marginTop: 8, ...oneLine }}>{scenario.title}</div>
      <div style={{ fontSize: 13, color: colors.sub, ...oneLine }}>{scenario.note ?? `#${scenario.tab && scenario.tab !== 'home' ? `/${scenario.tab}` : scenario.route}`}</div>
    </a>
  );
}
