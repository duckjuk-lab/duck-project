/** CMS 가 운영하는 서비스. 새 서비스는 여기에 한 줄 더하고 env 를 넣으면 같은 메뉴 틀에 붙는다. */
export type ServiceId = 'dukbune';
export type ServiceKey = ServiceId | 'all';

export type Service = {
  id: ServiceId;
  name: string;
  /** 상단·표에서 서비스를 구분하는 작은 색 점 */
  dot: string;
  /** 서버 env 이름 앞부분: <PREFIX>_SUPABASE_URL, <PREFIX>_SUPABASE_SERVICE_ROLE_KEY */
  envPrefix: string;
};

export const SERVICES: readonly Service[] = [
  { id: 'dukbune', name: '덕분에', dot: '#ffb800', envPrefix: 'DUKBUNE' },
];

export function isServiceKey(v: string): v is ServiceKey {
  return v === 'all' || SERVICES.some((s) => s.id === v);
}

export function serviceById(id: ServiceId): Service {
  const s = SERVICES.find((x) => x.id === id);
  if (!s) throw new Error(`unknown service: ${id}`);
  return s;
}
