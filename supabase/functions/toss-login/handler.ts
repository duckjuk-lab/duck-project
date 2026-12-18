import { TossApiError, type TossApi, type TossReferrer } from '../_shared/toss.ts';

export interface Session {
  access_token: string;
  refresh_token: string;
  expires_at?: number;
}

export interface LoginDeps {
  toss: Pick<TossApi, 'generateToken' | 'userKey'>;
  /** 토스 사용자마다 하나인 Supabase 로그인 사용자. 이미 있으면 그대로 둔다 */
  ensureAuthUser(email: string): Promise<void>;
  /** 그 사용자로 들어가는 일회용 링크 (메일은 보내지 않는다) */
  magicLink(email: string): Promise<{ authUid: string; tokenHash: string }>;
  verifyMagicLink(tokenHash: string): Promise<Session>;
  linkTossUser(authUid: string, userKey: string): Promise<void>;
}

export interface Reply {
  status: number;
  body: Record<string, unknown>;
}

/**
 * 토스 사용자의 Supabase 로그인 사용자 이메일. 실제 메일 주소가 아니다 (.invalid 는 쓰지 않는 최상위 도메인).
 * 토스 개인정보(이름·전화번호 등)는 받지 않는다: userKey 만으로 회원을 찾는다.
 */
export function emailForTossUser(userKey: string): string {
  return `toss-${userKey}@toss.invalid`;
}

const referrers: readonly TossReferrer[] = ['DEFAULT', 'SANDBOX'];

/**
 * appLogin() 의 인가 코드 → 토스 userKey → Supabase 세션.
 * 회원이 없으면 만들고(가입 트리거가 지갑·오리를 만든다) auth_links(provider='toss') 로 잇는다.
 */
export async function handleTossLogin(input: unknown, deps: LoginDeps): Promise<Reply> {
  const body = (input ?? {}) as { authorizationCode?: unknown; referrer?: unknown };
  if (typeof body.authorizationCode !== 'string' || body.authorizationCode.length === 0 || !referrers.includes(body.referrer as TossReferrer)) {
    return { status: 400, body: { error: 'bad_request' } };
  }
  try {
    const accessToken = await deps.toss.generateToken(body.authorizationCode, body.referrer as TossReferrer);
    const userKey = await deps.toss.userKey(accessToken);
    const email = emailForTossUser(userKey);
    await deps.ensureAuthUser(email);
    const link = await deps.magicLink(email);
    await deps.linkTossUser(link.authUid, userKey);
    const session = await deps.verifyMagicLink(link.tokenHash);
    return { status: 200, body: { access_token: session.access_token, refresh_token: session.refresh_token, expires_at: session.expires_at ?? null } };
  } catch (e) {
    if (e instanceof TossApiError && e.code === 'invalid_grant') return { status: 401, body: { error: 'toss_login_expired' } };
    if (e instanceof TossApiError) return { status: 502, body: { error: 'toss_unavailable' } };
    return { status: 500, body: { error: 'login_failed' } };
  }
}
