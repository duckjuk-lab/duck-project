/**
 * 앱인토스 파트너 API (토스 로그인). 모든 호출은 mTLS(콘솔에서 받은 클라이언트 인증서)로 한다.
 * 문서: developers-apps-in-toss.toss.im/documentation/common/authentication/toss-login.md
 * Deno·Node 어디서나 돌도록 fetch 만 받는다 (mTLS 는 넘겨받는 fetch 가 맡는다).
 */
export const tossApiBase = 'https://apps-in-toss-api.toss.im';

export type TossReferrer = 'DEFAULT' | 'SANDBOX';

export class TossApiError extends Error {
  constructor(
    message: string,
    /** invalid_grant: 인가 코드가 만료·재사용됐거나 토큰이 잘못됨 */
    readonly code: string,
    readonly status: number,
  ) {
    super(message);
  }
}

type FetchFn = (input: string, init?: RequestInit) => Promise<Response>;

async function readSuccess<T>(res: Response, what: string): Promise<T> {
  const body = (await res.json().catch(() => null)) as
    | { resultType?: string; success?: T; error?: string | { errorCode?: string; reason?: string } }
    | null;
  if (res.ok && body?.resultType === 'SUCCESS' && body.success) return body.success;
  const err = body?.error;
  const code = typeof err === 'string' ? err : (err?.errorCode ?? `http_${res.status}`);
  throw new TossApiError(`${what} 실패: ${code}`, code, res.status);
}

export function createTossApi(fetchFn: FetchFn, base: string = tossApiBase) {
  return {
    /** 인가 코드(10분·1회용) → 액세스 토큰 (1시간) */
    async generateToken(authorizationCode: string, referrer: TossReferrer): Promise<string> {
      const res = await fetchFn(`${base}/api-partner/v1/apps-in-toss/user/oauth2/generate-token`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ authorizationCode, referrer }),
      });
      const s = await readSuccess<{ accessToken?: string }>(res, 'generate-token');
      if (!s.accessToken) throw new TossApiError('generate-token: accessToken 없음', 'no_access_token', res.status);
      return s.accessToken;
    },

    /** 로그인한 토스 사용자 키. 미니앱마다 다르고, 연결을 끊었다 다시 이어도 같다 (암호화되지 않은 값) */
    async userKey(accessToken: string): Promise<string> {
      const res = await fetchFn(`${base}/api-partner/v1/apps-in-toss/user/oauth2/login-me`, {
        method: 'GET',
        headers: { Authorization: `Bearer ${accessToken}` },
      });
      const s = await readSuccess<{ userKey?: number | string }>(res, 'login-me');
      const key = s.userKey === undefined || s.userKey === null ? '' : String(s.userKey);
      if (!/^[0-9]+$/.test(key)) throw new TossApiError('login-me: userKey 없음', 'no_user_key', res.status);
      return key;
    },
  };
}

export type TossApi = ReturnType<typeof createTossApi>;
