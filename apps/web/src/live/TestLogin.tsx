import { useState, type CSSProperties, type FormEvent } from 'react';
import { client } from './runtime';

/** 로그인 실패 이유를 사람 말로. 계정이 있는지 없는지는 알려 주지 않는다 */
function reasonOf(error: { code?: string; status?: number }): string {
  if (error.code === 'invalid_credentials') return '이메일이나 비밀번호가 맞지 않아요';
  if (error.code === 'email_not_confirmed') return '아직 확인되지 않은 계정이에요. Supabase 에서 이메일 확인을 켜 주세요';
  if (error.status === 429) return '너무 여러 번 시도했어요. 잠시 뒤 다시 해 주세요';
  return '연결하지 못했어요. 잠시 뒤 다시 해 주세요';
}

const field: CSSProperties = { width: '100%', boxSizing: 'border-box', height: 52, padding: '0 16px', border: '1px solid #d9d9de', borderRadius: 12, font: 'inherit', fontSize: 16, color: '#222' };

/** 테스트 계정 로그인. 가입은 없다: 계정은 Supabase 대시보드에서만 만든다 */
export function TestLogin() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState<string | null>(null);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    if (busy) return;
    setBusy(true);
    setMessage(null);
    // 성공하면 LiveApp 이 세션을 보고 앱을 연다
    const { error } = await client.auth.signInWithPassword({ email: email.trim(), password });
    if (error) setMessage(reasonOf(error));
    setBusy(false);
  };

  return (
    <form onSubmit={(e) => void submit(e)} style={{ flex: 1, minWidth: 0, display: 'flex', flexDirection: 'column', justifyContent: 'center', gap: 12, padding: 24, background: '#fff', color: '#222' }}>
      <h1 style={{ margin: 0, fontSize: 28 }}>덕분에 테스트</h1>
      <p style={{ margin: '0 0 12px', fontSize: 15, lineHeight: 1.5, color: '#666', wordBreak: 'keep-all' }}>테스트 계정으로 로그인해 주세요. 여기서 한 일은 개발 DB에 저장돼요.</p>
      <label style={{ fontSize: 14, fontWeight: 600 }}>
        이메일
        <input type="email" name="email" autoComplete="username" required value={email} onChange={(e) => setEmail(e.target.value)} style={{ ...field, marginTop: 6 }} />
      </label>
      <label style={{ fontSize: 14, fontWeight: 600 }}>
        비밀번호
        <input type="password" name="password" autoComplete="current-password" required value={password} onChange={(e) => setPassword(e.target.value)} style={{ ...field, marginTop: 6 }} />
      </label>
      <p role="alert" style={{ margin: 0, minHeight: 20, fontSize: 14, color: '#b3261e', wordBreak: 'keep-all' }}>
        {message}
      </p>
      <button type="submit" disabled={busy} style={{ height: 54, border: 0, borderRadius: 14, background: '#b4531a', color: '#fff', font: 'inherit', fontSize: 17, fontWeight: 700, opacity: busy ? 0.6 : 1, cursor: 'pointer' }}>
        {busy ? '로그인하는 중…' : '로그인'}
      </button>
    </form>
  );
}
