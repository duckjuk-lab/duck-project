/** 운영자 역할과 할 수 있는 일. DB 의 admin_members.role 과 같은 값. */
export type Role = 'owner' | 'ops' | 'marketing' | 'dev' | 'viewer';

export const ROLE_LABEL: Record<Role, string> = {
  owner: '대표',
  ops: '운영',
  marketing: '마케팅',
  dev: '개발',
  viewer: '보기만',
};

export type Perm =
  | 'members.view' // 회원 개인정보(이메일)와 문의 보기
  | 'members.sanction'
  | 'support.answer'
  | 'exchange.review'
  | 'products.edit'
  | 'points.adjust'
  | 'content.edit' // 퀴즈, 룰렛 확률
  | 'notices.edit'
  | 'flags.edit'
  | 'audit.view'
  | 'admins.manage';

const PERMS: Record<Role, readonly Perm[]> = {
  owner: [
    'members.view', 'members.sanction', 'support.answer', 'exchange.review', 'products.edit',
    'points.adjust', 'content.edit', 'notices.edit', 'flags.edit', 'audit.view', 'admins.manage',
  ],
  ops: ['members.view', 'members.sanction', 'support.answer', 'exchange.review', 'products.edit', 'points.adjust', 'content.edit'],
  marketing: ['notices.edit'],
  dev: ['members.view', 'flags.edit', 'audit.view'],
  viewer: [],
};

export function can(role: Role, perm: Perm): boolean {
  return PERMS[role].includes(perm);
}

export function isRole(v: string): v is Role {
  return v in ROLE_LABEL;
}
