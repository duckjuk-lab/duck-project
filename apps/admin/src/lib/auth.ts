import 'server-only';

import { redirect } from 'next/navigation';
import { cache } from 'react';

import { can, isRole, type Perm, type Role } from './roles';
import { isServiceKey, SERVICES, type ServiceId, type ServiceKey } from './services';
import { createAuthServerClient } from './supabase/auth-server';
import { controlDb } from './supabase/service-db';

export type Admin = {
  userId: string;
  email: string;
  role: Role;
  services: ServiceId[];
};

/** 로그인한 운영자. 로그인 안 했으면 /login, 운영자 목록에 없으면 /no-access. */
export const requireAdmin = cache(async (): Promise<Admin> => {
  const auth = await createAuthServerClient();
  // 서명만 확인해 인증 서버 왕복을 줄인다. 운영자에서 빠졌는지는 아래에서 매번 DB 로 확인한다.
  const { data } = await auth.auth.getClaims();
  const userId = data?.claims.sub;
  if (!userId) redirect('/login');

  const { data: row } = await controlDb()
    .from('admin_members')
    .select('email, role, services')
    .eq('user_id', userId)
    .maybeSingle();
  if (!row || !isRole(row.role)) redirect('/no-access');

  const services = SERVICES.map((s) => s.id).filter((id) => row.services.includes(id));
  if (services.length === 0) redirect('/no-access');
  return { userId, email: row.email, role: row.role, services };
});

/** URL 의 서비스 값을 확인한다. 'all' 은 맡은 서비스를 합쳐 본다. */
export function canSeeService(admin: Admin, key: string): key is ServiceKey {
  if (!isServiceKey(key)) return false;
  return key === 'all' || admin.services.includes(key);
}

export class Forbidden extends Error {
  constructor() {
    super('이 작업을 할 권한이 없어요.');
  }
}

/** 서버 액션 시작에서 부른다: 운영자이고, 그 서비스를 맡았고, 그 일을 할 수 있는지. */
export async function requirePerm(service: string, perm: Perm): Promise<Admin & { service: ServiceId }> {
  const admin = await requireAdmin();
  if (service === 'all' || !canSeeService(admin, service) || !can(admin.role, perm)) throw new Forbidden();
  return { ...admin, service: service as ServiceId };
}
