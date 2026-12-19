/** 서버 호출 실패. code 는 Postgres/PostgREST 오류 코드 (예: 'P0001' 은 RPC 가 일부러 막은 것) */
export class ApiError extends Error {
  constructor(
    message: string,
    readonly code?: string,
    readonly details?: string,
  ) {
    super(message);
    this.name = 'ApiError';
  }
}

interface ErrorLike {
  message: string;
  code?: string;
  details?: string;
}

/** supabase-js 응답에서 성공 때의 data 를 꺼내고, 오류면 ApiError 로 던진다 */
export function unwrap<R extends { data: unknown; error: ErrorLike | null }>(result: R): Extract<R, { error: null }>['data'] {
  if (result.error) throw new ApiError(result.error.message, result.error.code, result.error.details);
  return result.data as Extract<R, { error: null }>['data'];
}

/**
 * RPC 가 일부러 막은 이유. 서버는 `raise exception 'limit_reached' using errcode = 'P0001'` 처럼
 * 이유를 메시지에 넣으므로 code 가 아니라 message 를 본다.
 */
export function rejectReason(e: unknown): string | null {
  return e instanceof ApiError ? e.message : null;
}

/** 서버가 요청을 받고 일부러 막았는지. 아니면 연결이 끊긴 것일 수 있어 같은 요청 id 로 다시 보내도 된다 */
export function isRejected(e: unknown): boolean {
  return e instanceof ApiError && e.code === 'P0001';
}
