// Edge Function 의 순수 로직 테스트 (Node·Vitest). Deno 실행부(index.ts)는 샌드박스에서 확인한다.
import { describe, expect, it, vi } from 'vitest';
import { createTossApi, TossApiError } from './_shared/toss.ts';
import { emailForTossUser, handleTossLogin, type LoginDeps } from './toss-login/handler.ts';
import { handleTossUnlink } from './toss-unlink/handler.ts';

const json = (status: number, body: unknown) => new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

describe('토스 파트너 API', () => {
  it('인가 코드를 토큰으로 바꾸고 userKey 를 읽는다', async () => {
    const fetchFn = vi.fn(async (url: string) =>
      url.endsWith('/generate-token')
        ? json(200, { resultType: 'SUCCESS', success: { accessToken: 'at', tokenType: 'Bearer', expiresIn: 3599 } })
        : json(200, { resultType: 'SUCCESS', success: { userKey: 443731104, scope: 'user_key,user_name', name: '암호문' } }),
    );
    const toss = createTossApi(fetchFn);
    expect(await toss.generateToken('code', 'SANDBOX')).toBe('at');
    expect(await toss.userKey('at')).toBe('443731104');
    expect(JSON.parse(fetchFn.mock.calls[0]![1]!.body as string)).toEqual({ authorizationCode: 'code', referrer: 'SANDBOX' });
    expect((fetchFn.mock.calls[1]![1]!.headers as Record<string, string>).Authorization).toBe('Bearer at');
  });

  it('만료·재사용 코드는 invalid_grant 로 알린다', async () => {
    const toss = createTossApi(async () => json(400, { error: 'invalid_grant' }));
    await expect(toss.generateToken('old', 'DEFAULT')).rejects.toMatchObject({ code: 'invalid_grant' });
    const fail = createTossApi(async () => json(200, { resultType: 'FAIL', error: { errorCode: 'INTERNAL_ERROR', reason: 'x' } }));
    await expect(fail.userKey('at')).rejects.toMatchObject({ code: 'INTERNAL_ERROR' });
  });
});

function loginDeps(over: Partial<LoginDeps> = {}): LoginDeps & { calls: string[] } {
  const calls: string[] = [];
  return {
    calls,
    toss: { generateToken: async () => 'at', userKey: async () => '1001' },
    ensureAuthUser: async (email) => void calls.push(`user ${email}`),
    magicLink: async (email) => (calls.push(`link ${email}`), { authUid: 'uid-1', tokenHash: 'hash' }),
    verifyMagicLink: async () => ({ access_token: 'sa', refresh_token: 'sr', expires_at: 123 }),
    linkTossUser: async (uid, key) => void calls.push(`link-toss ${uid} ${key}`),
    ...over,
  };
}

describe('토스 로그인 함수', () => {
  it('userKey 로 회원을 만들거나 찾아 세션을 돌려준다', async () => {
    const deps = loginDeps();
    const r = await handleTossLogin({ authorizationCode: 'c', referrer: 'DEFAULT' }, deps);
    expect(r).toEqual({ status: 200, body: { access_token: 'sa', refresh_token: 'sr', expires_at: 123 } });
    expect(deps.calls).toEqual([`user ${emailForTossUser('1001')}`, 'link toss-1001@toss.invalid', 'link-toss uid-1 1001']);
  });

  it('잘못된 요청과 실패를 나눠 알린다', async () => {
    expect((await handleTossLogin({ authorizationCode: '', referrer: 'DEFAULT' }, loginDeps())).status).toBe(400);
    expect((await handleTossLogin({ authorizationCode: 'c', referrer: 'PROD' }, loginDeps())).status).toBe(400);
    const expired = loginDeps({ toss: { generateToken: async () => Promise.reject(new TossApiError('x', 'invalid_grant', 400)), userKey: async () => '1' } });
    expect(await handleTossLogin({ authorizationCode: 'c', referrer: 'SANDBOX' }, expired)).toEqual({ status: 401, body: { error: 'toss_login_expired' } });
    const down = loginDeps({ toss: { generateToken: async () => 'at', userKey: async () => Promise.reject(new TossApiError('x', 'INTERNAL_ERROR', 500)) } });
    expect((await handleTossLogin({ authorizationCode: 'c', referrer: 'SANDBOX' }, down)).status).toBe(502);
    const linked = loginDeps({ linkTossUser: async () => Promise.reject(new Error('toss_key_linked_elsewhere')) });
    expect(await handleTossLogin({ authorizationCode: 'c', referrer: 'DEFAULT' }, linked)).toEqual({ status: 500, body: { error: 'login_failed' } });
  });
});

describe('토스 연결 끊기 콜백', () => {
  const ended: string[] = [];
  const deps = { expectedBasicAuth: 'aWQ6cHc=', endSessions: async (k: string) => (ended.push(k), 1) };
  const req = (method: string, authorization: string | null, query = '', body?: unknown) => ({
    method,
    authorization,
    query: new URLSearchParams(query),
    json: async () => body,
  });

  it('Basic 인증이 맞을 때만 받는다', async () => {
    expect((await handleTossUnlink(req('GET', null, 'userKey=1&referrer=UNLINK'), deps)).status).toBe(401);
    expect((await handleTossUnlink(req('GET', 'Basic aWQ6cHd4', 'userKey=1&referrer=UNLINK'), deps)).status).toBe(401);
    expect((await handleTossUnlink(req('GET', 'Basic x', ''), { ...deps, expectedBasicAuth: '' })).status).toBe(401);
  });

  it('GET 쿼리와 POST 본문 모두 받아 세션을 지운다', async () => {
    expect(await handleTossUnlink(req('GET', 'Basic aWQ6cHc=', 'userKey=1001&referrer=UNLINK'), deps)).toEqual({ status: 200, body: { ok: true, ended: 1 } });
    expect((await handleTossUnlink(req('POST', 'Basic aWQ6cHc=', '', { userKey: 1002, referrer: 'WITHDRAWAL_TOSS' }), deps)).status).toBe(200);
    expect(ended).toEqual(['1001', '1002']);
    expect((await handleTossUnlink(req('POST', 'Basic aWQ6cHc=', '', { userKey: 'x', referrer: 'UNLINK' }), deps)).status).toBe(400);
    expect((await handleTossUnlink(req('POST', 'Basic aWQ6cHc=', '', { userKey: 1, referrer: 'BYE' }), deps)).status).toBe(400);
  });
});
