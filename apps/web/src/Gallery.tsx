import { PreviewApp } from './PreviewApp';
import { phone } from './PhoneFrame';
import { sections } from './scenarios';

const scale = 0.42;

/** 화면 모음: 모든 화면과 평소엔 보기 어려운 상태를 작게 모아 보여 준다. 누르면 그 화면이 앱처럼 열린다 */
export function Gallery() {
  return (
    <div style={{ flex: 1, padding: '24px 12px 64px', maxWidth: 1200, margin: '0 auto' }}>
      <h1 style={{ fontSize: 24, margin: '0 0 4px' }}>덕분에 · 화면 모음</h1>
      <p style={{ margin: '0 0 8px', color: '#666', fontSize: 14 }}>
        예시 데이터로 도는 미리보기예요. 서버·로그인·실제 광고는 없고, 새로고침하면 처음 상태로 돌아가요. 토스 칸의 맨 위 막대는 토스 앱이 그리는 내비게이션 바 흉내예요.
      </p>
      <p style={{ margin: '0 0 24px', fontSize: 14 }}>
        <a href="#/">앱 처음부터 둘러보기 →</a>
      </p>
      {sections.map((section, si) => (
        <section key={section.title} style={{ marginBottom: 32 }}>
          <h2 style={{ fontSize: 18, margin: '0 0 12px' }}>{section.title}</h2>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 16 }}>
            {section.items.map((s, i) => (
              <a key={s.id} href={`#/gallery/${s.id}`} style={{ textDecoration: 'none', color: 'inherit', width: phone.width * scale }} data-testid={`gallery-${si}-${i}`}>
                <div style={{ width: phone.width * scale, height: phone.height * scale, overflow: 'hidden', borderRadius: 14, background: '#fff', boxShadow: '0 2px 10px rgba(0,0,0,0.12)', position: 'relative' }}>
                  <div style={{ width: phone.width, height: phone.height, transform: `scale(${scale})`, transformOrigin: 'top left', pointerEvents: 'none', display: 'flex' }} aria-hidden>
                    <PreviewApp scenario={s} />
                  </div>
                </div>
                <div style={{ fontSize: 14, fontWeight: 600, marginTop: 8 }}>{s.title}</div>
                {s.note ? <div style={{ fontSize: 12, color: '#777', marginTop: 2 }}>{s.note}</div> : null}
              </a>
            ))}
          </div>
        </section>
      ))}
    </div>
  );
}
