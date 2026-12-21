import { useEffect, useState } from 'react';
import { AppShell } from '../AppShell';
import { PhoneFrame } from '../PhoneFrame';
import { TestLogin } from './TestLogin';
import { api, client, livePlatform, signOut } from './runtime';

/** 테스트 사이트: 테스트 계정으로 로그인하면 개발 DB(duck-dev)에 붙은 앱이 열린다 */
export function LiveApp() {
  /** undefined: 확인하는 중, null: 로그인 전 */
  const [userId, setUserId] = useState<string | null | undefined>(undefined);
  useEffect(() => {
    document.title = '덕분에 · 테스트';
    // 처음 한 번 INITIAL_SESSION 으로 지금 세션을 알려 준다
    const { data } = client.auth.onAuthStateChange((_event, session) => setUserId(session?.user.id ?? null));
    return () => data.subscription.unsubscribe();
  }, []);
  // key: 계정이 바뀌면 화면·읽어 둔 데이터를 처음부터 새로 만든다
  return <PhoneFrame>{userId === undefined ? null : userId === null ? <TestLogin /> : <SignedIn key={userId} userId={userId} />}</PhoneFrame>;
}

function SignedIn({ userId }: { userId: string }) {
  const [platform] = useState(() => livePlatform(userId));
  return (
    <AppShell
      platform={platform}
      api={api}
      onboarded
      browserBack
      barRight={
        <button type="button" onClick={() => void signOut()} style={{ height: 32, padding: '0 12px', border: '1px solid #e5e5ea', borderRadius: 999, background: '#fff', color: '#222', font: 'inherit', fontSize: 13, cursor: 'pointer' }}>
          로그아웃
        </button>
      }
    />
  );
}
