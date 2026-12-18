'use server';

import { revalidatePath } from 'next/cache';

import { must, run, str, type ActionState } from '@/lib/action';
import { audit } from '@/lib/audit';
import { requirePerm } from '@/lib/auth';
import { serviceDb } from '@/lib/supabase/service-db';

/**
 * 교환 검토. 기프티콘 공급사 연동 전이라 승인은 "운영자가 직접 보냈다"는 확정이다.
 *   승인 → succeeded (보낸 쿠폰·주문 번호를 남길 수 있다)
 *   거절 → failed (settle_redemption 이 포인트를 돌려준다)
 *   보류 → 상태는 그대로, 사유만 감사 로그에 남긴다
 */
export async function reviewRedemption(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'exchange.review');
    const id = str(form, 'id');
    const intent = str(form, 'intent');
    const reason = str(form, 'reason');
    const ref = str(form, 'provider_ref');
    const db = serviceDb(admin.service);

    const before = must(await db.from('redemptions').select('*').eq('id', id).single());

    if (intent === 'hold') {
      if (reason.length < 2) throw new Error('보류 사유를 적어 주세요.');
      await audit({ adminId: admin.userId, service: admin.service, action: 'redemption.hold', table: 'redemptions', targetId: id, before, reason });
      revalidatePath(`/${admin.service}`, 'layout');
      return '보류했어요.';
    }
    if (intent !== 'approve' && intent !== 'reject') throw new Error('알 수 없는 요청이에요.');
    if (intent === 'reject' && reason.length < 2) throw new Error('거절 사유를 적어 주세요. 회원 문의에 답할 때 써요.');

    const status = intent === 'approve' ? 'succeeded' : 'failed';
    const result = must(await db.rpc('settle_redemption', { p_redemption_id: id, p_status: status, p_provider_ref: ref || undefined }));
    await audit({
      adminId: admin.userId, service: admin.service, action: `redemption.${intent}`, table: 'redemptions', targetId: id,
      before, after: result, reason: reason || undefined,
    });
    revalidatePath(`/${admin.service}`, 'layout');
    return intent === 'approve' ? '승인했어요.' : '거절하고 포인트를 돌려줬어요.';
  });
}

export async function updateProduct(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'products.edit');
    const id = str(form, 'id');
    const cost = Number(str(form, 'point_cost'));
    const stockRaw = str(form, 'stock');
    const stock = stockRaw === '' ? null : Number(stockRaw);
    if (!Number.isInteger(cost) || cost <= 0) throw new Error('포인트는 1 이상 정수로 적어 주세요.');
    if (stock !== null && (!Number.isInteger(stock) || stock < 0)) throw new Error('재고는 0 이상 정수로, 무제한이면 비워 주세요.');
    const patch = { point_cost: cost, stock, enabled: form.get('enabled') === 'on' };

    const db = serviceDb(admin.service);
    const before = must(await db.from('reward_products').select('*').eq('id', id).single());
    const after = must(await db.from('reward_products').update(patch).eq('id', id).select('*').single());
    await audit({ adminId: admin.userId, service: admin.service, action: 'product.update', table: 'reward_products', targetId: id, before, after });
    revalidatePath(`/${admin.service}`, 'layout');
    return '저장했어요.';
  });
}
