import 'server-only';

import { Forbidden } from './auth';

export type ActionState = { ok: boolean; message: string } | null;

/** 서버 액션을 감싼다: 성공 문구 또는 사람이 읽을 오류 문구를 돌려준다. */
export async function run(fn: () => Promise<string>): Promise<ActionState> {
  try {
    return { ok: true, message: await fn() };
  } catch (e) {
    if (e instanceof Forbidden) return { ok: false, message: e.message };
    if (e && typeof e === 'object' && 'digest' in e) throw e; // redirect() 등 Next 내부 신호
    return { ok: false, message: friendly(e) };
  }
}

const KNOWN: Record<string, string> = {
  insufficient_balance: '잔액보다 많이 뺄 수 없어요.',
  invalid_delta: '포인트는 1 이상 100,000 이하로 적어 주세요.',
  reason_required: '사유를 2자 이상 적어 주세요.',
  user_not_found: '회원을 찾지 못했어요.',
  odds_change_needs_3_days_notice: '확률 변경은 3일 뒤부터 적용할 수 있어요.',
  odds_already_effective: '이미 적용된 확률은 바꾸거나 지울 수 없어요.',
  roulette_odds_valid: '확률은 모두 1 이상이고 합이 100이어야 해요.',
  redemption_not_found: '교환 건을 찾지 못했어요.',
};

function friendly(e: unknown): string {
  const msg = e instanceof Error ? e.message : String(e);
  for (const [key, text] of Object.entries(KNOWN)) if (msg.includes(key)) return text;
  return msg || '처리하지 못했어요. 잠시 뒤 다시 해 주세요.';
}

type Res<T> = { data: T | null; error: { message: string } | null };

/** Supabase 오류를 예외로 바꾸고, 결과가 없으면 그것도 오류로 본다 */
export function must<R extends Res<unknown>>(res: R): NonNullable<R['data']> {
  if (res.error) throw new Error(res.error.message);
  if (res.data == null) throw new Error('찾는 데이터가 없어요.');
  return res.data as NonNullable<R['data']>;
}

/** 없을 수 있는 결과 (maybeSingle, delete) */
export function maybe<R extends Res<unknown>>(res: R): R['data'] | null {
  if (res.error) throw new Error(res.error.message);
  return res.data;
}

export function str(form: FormData, key: string): string {
  const v = form.get(key);
  return typeof v === 'string' ? v.trim() : '';
}
