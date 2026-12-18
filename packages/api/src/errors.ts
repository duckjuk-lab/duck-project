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
