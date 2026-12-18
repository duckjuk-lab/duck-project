'use server';

import { randomUUID } from 'node:crypto';

import { revalidatePath } from 'next/cache';

import { must, run, str, type ActionState } from '@/lib/action';
import { audit } from '@/lib/audit';
import { requirePerm } from '@/lib/auth';
import { serviceDb } from '@/lib/supabase/service-db';

/** 제재·해제. 탈퇴한 회원은 바꾸지 않는다. */
export async function setMemberStatus(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'members.sanction');
    const id = str(form, 'id');
    const status = str(form, 'intent') === 'suspend' ? 'suspended' : 'active';
    const reason = str(form, 'reason');
    if (reason.length < 2) throw new Error('사유를 적어 주세요.');

    const db = serviceDb(admin.service);
    const before = must(await db.from('users').select('id, status').eq('id', id).single());
    if (before.status === 'withdrawn') throw new Error('탈퇴한 회원이에요.');
    const after = must(await db.from('users').update({ status }).eq('id', id).select('id, status').single());
    await audit({ adminId: admin.userId, service: admin.service, action: status === 'suspended' ? 'member.suspend' : 'member.unsuspend', table: 'users', targetId: id, before, after, reason });
    revalidatePath(`/${admin.service}`, 'layout');
    return status === 'suspended' ? '이용을 막았어요.' : '다시 쓸 수 있게 했어요.';
  });
}

/** 포인트 수동 지급·차감. 폼마다 키를 하나 만들어 두 번 눌러도 한 번만 반영된다. */
export async function adjustPoints(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'points.adjust');
    const userId = str(form, 'user_id');
    const amount = Number(str(form, 'amount'));
    const sign = str(form, 'intent') === 'deduct' ? -1 : 1;
    const reason = str(form, 'reason');
    const key = str(form, 'key') || randomUUID();
    if (!Number.isInteger(amount) || amount <= 0) throw new Error('포인트는 1 이상 정수로 적어 주세요.');

    const row = must(await serviceDb(admin.service).rpc('admin_adjust_points', {
      p_user_id: userId, p_delta: sign * amount, p_reason: reason, p_idempotency_key: key,
    }));
    await audit({ adminId: admin.userId, service: admin.service, action: sign > 0 ? 'points.grant' : 'points.deduct', table: 'users', targetId: userId, after: row, reason });
    revalidatePath(`/${admin.service}`, 'layout');
    return `${sign > 0 ? '지급' : '차감'}했어요. 잔액 ${row.balance_after.toLocaleString('ko-KR')}P`;
  });
}
