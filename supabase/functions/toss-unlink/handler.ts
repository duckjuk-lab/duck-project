export type UnlinkReason = 'UNLINK' | 'WITHDRAWAL_TERMS' | 'WITHDRAWAL_TOSS';

export interface UnlinkDeps {
  /** 콘솔에 넣은 Basic 인증 값 (base64). 비어 있으면 모두 거절한다 */
  expectedBasicAuth: string;
  endSessions(userKey: string): Promise<number>;
}

const reasons: readonly UnlinkReason[] = ['UNLINK', 'WITHDRAWAL_TERMS', 'WITHDRAWAL_TOSS'];

/** 시간 차로 값을 알아내지 못하게 길이와 상관없이 끝까지 비교한다 */
function sameText(a: string, b: string): boolean {
  let diff = a.length ^ b.length;
  for (let i = 0; i < Math.max(a.length, b.length); i++) diff |= (a.charCodeAt(i) || 0) ^ (b.charCodeAt(i) || 0);
  return diff === 0;
}

/**
 * 토스 "연결 끊기" 콜백. 토스가 콘솔에 등록한 주소로 GET(쿼리) 또는 POST(JSON) 로 userKey·referrer 를 보낸다.
 * 끊으면 로그인 세션만 지운다. 포인트·펫은 남겨 두고, 같은 토스 계정으로 다시 로그인하면 이어서 쓴다
 * (토스 회원 탈퇴 WITHDRAWAL_TOSS 뒤에는 토스가 새 userKey 를 주므로 다시 이어지지 않는다).
 */
export async function handleTossUnlink(
  req: { method: string; authorization: string | null; query: URLSearchParams; json: () => Promise<unknown> },
  deps: UnlinkDeps,
): Promise<{ status: number; body: Record<string, unknown> }> {
  const auth = req.authorization ?? '';
  if (!deps.expectedBasicAuth || !sameText(auth, `Basic ${deps.expectedBasicAuth}`)) return { status: 401, body: { error: 'unauthorized' } };

  let userKey: unknown;
  let referrer: unknown;
  if (req.method === 'GET') {
    userKey = req.query.get('userKey');
    referrer = req.query.get('referrer');
  } else if (req.method === 'POST') {
    const body = ((await req.json().catch(() => null)) ?? {}) as { userKey?: unknown; referrer?: unknown };
    userKey = body.userKey;
    referrer = body.referrer;
  } else {
    return { status: 405, body: { error: 'method_not_allowed' } };
  }

  const key = typeof userKey === 'number' || typeof userKey === 'string' ? String(userKey) : '';
  if (!/^[0-9]+$/.test(key) || !reasons.includes(referrer as UnlinkReason)) return { status: 400, body: { error: 'bad_request' } };

  const ended = await deps.endSessions(key);
  return { status: 200, body: { ok: true, ended } };
}
