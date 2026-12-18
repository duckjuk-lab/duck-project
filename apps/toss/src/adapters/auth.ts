import type { ApiClient } from '@dukbune/api';
import type { AuthService } from '@dukbune/platform';

export interface TossLoginSdk {
  appLogin(): Promise<{ authorizationCode: string; referrer: 'DEFAULT' | 'SANDBOX' }>;
}

export class TossLoginError extends Error {
  constructor(
    message: string,
    /** cancelled: 토스 로그인 화면에서 닫음 · expired: 인가 코드 만료 · server: 서버 실패 */
    readonly reason: 'cancelled' | 'expired' | 'server',
  ) {
    super(message);
  }
}

/**
 * 토스 로그인: appLogin() 인가 코드 → Edge Function toss-login → Supabase 세션.
 * 토스 개인정보는 받지 않고 토스 userKey 로만 회원을 찾는다 (supabase/functions/toss-login).
 */
export function createTossAuth(deps: { sdk: TossLoginSdk; client: ApiClient }): AuthService {
  return {
    async signIn(method) {
      if (method !== 'toss') throw new Error(`미니앱은 토스 로그인만 써요: ${method}`);
      const code = await deps.sdk.appLogin().catch(() => {
        throw new TossLoginError('토스 로그인을 마치지 않았어요', 'cancelled');
      });
      const { data, error } = await deps.client.functions.invoke<{ access_token?: string; refresh_token?: string; error?: string }>('toss-login', {
        body: { authorizationCode: code.authorizationCode, referrer: code.referrer },
      });
      if (error || !data?.access_token || !data.refresh_token) {
        const expired = data?.error === 'toss_login_expired' || /401/.test(String(error?.message ?? ''));
        throw new TossLoginError('로그인하지 못했어요', expired ? 'expired' : 'server');
      }
      const { error: sessionError } = await deps.client.auth.setSession({ access_token: data.access_token, refresh_token: data.refresh_token });
      if (sessionError) throw new TossLoginError('로그인하지 못했어요', 'server');
    },
    async signOut() {
      await deps.client.auth.signOut();
    },
  };
}
