// 토스 연결 끊기 콜백. 비밀값: TOSS_UNLINK_BASIC_AUTH (콘솔 콜백 설정의 Basic 인증 값, base64)
import { createClient } from 'npm:@supabase/supabase-js@2';
import { handleTossUnlink } from './handler.ts';

const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
  auth: { persistSession: false, autoRefreshToken: false },
});

Deno.serve(async (req) => {
  const reply = await handleTossUnlink(
    { method: req.method, authorization: req.headers.get('Authorization'), query: new URL(req.url).searchParams, json: () => req.json() },
    {
      expectedBasicAuth: Deno.env.get('TOSS_UNLINK_BASIC_AUTH') ?? '',
      async endSessions(userKey) {
        const { data, error } = await admin.rpc('end_toss_sessions', { p_user_key: userKey });
        if (error) throw error;
        return (data as number | null) ?? 0;
      },
    },
  );
  return Response.json(reply.body, { status: reply.status });
});
