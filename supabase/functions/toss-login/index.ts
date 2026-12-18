// 토스 로그인 Edge Function. 비밀값(supabase secrets set):
//   TOSS_MTLS_CERT, TOSS_MTLS_KEY — 앱인토스 콘솔 > 개발 > mTLS 인증서 (PEM 원문)
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, SUPABASE_ANON_KEY — Supabase 가 넣어 준다
import { createClient } from 'npm:@supabase/supabase-js@2';
import { createTossApi, tossApiBase } from '../_shared/toss.ts';
import { handleTossLogin } from './handler.ts';

const url = Deno.env.get('SUPABASE_URL')!;
const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, { auth: { persistSession: false, autoRefreshToken: false } });
const anon = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, { auth: { persistSession: false, autoRefreshToken: false } });

// 토스 파트너 API 는 mTLS 로만 받는다.
// 로컬 검증에서는 TOSS_API_BASE 로 가짜 토스 서버를 가리키고 인증서 없이 부른다 (실제 토스 주소는 인증서 없이는 쓰지 않는다)
const tossBase = Deno.env.get('TOSS_API_BASE') ?? tossApiBase;
const cert = Deno.env.get('TOSS_MTLS_CERT');
const key = Deno.env.get('TOSS_MTLS_KEY');
if ((!cert || !key) && tossBase === tossApiBase) throw new Error('TOSS_MTLS_CERT·TOSS_MTLS_KEY 가 없어요');
const tossClient = cert && key ? Deno.createHttpClient({ cert, key }) : null;
const toss = createTossApi((input, init) => fetch(input, tossClient ? ({ ...init, client: tossClient } as RequestInit) : init), tossBase);

Deno.serve(async (req) => {
  if (req.method !== 'POST') return Response.json({ error: 'method_not_allowed' }, { status: 405 });
  const reply = await handleTossLogin(await req.json().catch(() => null), {
    toss,
    async ensureAuthUser(email) {
      const { error } = await admin.auth.admin.createUser({ email, email_confirm: true });
      // 이미 있는 사용자면 그대로 쓴다
      if (error && error.code !== 'email_exists') throw error;
    },
    async magicLink(email) {
      const { data, error } = await admin.auth.admin.generateLink({ type: 'magiclink', email });
      if (error || !data.user || !data.properties?.hashed_token) throw error ?? new Error('magic link 없음');
      return { authUid: data.user.id, tokenHash: data.properties.hashed_token };
    },
    async verifyMagicLink(tokenHash) {
      const { data, error } = await anon.auth.verifyOtp({ type: 'magiclink', token_hash: tokenHash });
      if (error || !data.session) throw error ?? new Error('세션 없음');
      return data.session;
    },
    async linkTossUser(authUid, userKey) {
      const { error } = await admin.rpc('link_toss_user', { p_auth_uid: authUid, p_user_key: userKey });
      if (error) throw error;
    },
  });
  if (reply.status >= 500) console.error('[toss-login]', reply.body);
  return Response.json(reply.body, { status: reply.status });
});
