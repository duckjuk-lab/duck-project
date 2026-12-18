/**
 * 서버 연결. 비어 있으면(null) 서버 없이 메모리 속 가짜 API 로 돈다 (지금 상태).
 * 토스 콘솔 등록·Edge Function 배포 뒤 dev 프로젝트 주소와 Publishable key 를 넣는다.
 * Publishable key 는 앱에 들어가도 되는 공개 키다 (권한은 RLS·RPC 가 막는다). 비밀 키는 절대 넣지 않는다.
 */
export const supabaseConfig: { url: string; publishableKey: string } | null = null;
