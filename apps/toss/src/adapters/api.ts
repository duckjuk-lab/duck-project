import { createMockApi, type Api } from '@dukbune/api';

/**
 * 서버 호출. 토스 로그인(개발자 계정·콘솔 등록 필요)이 붙기 전까지는 메모리 속 가짜 API 를 쓴다.
 * TODO: 토스 로그인 → Edge Function → Supabase 세션이 생기면 createApi(createApiClient(...)) 로 바꾼다.
 */
export const tossApi: Api = createMockApi();
