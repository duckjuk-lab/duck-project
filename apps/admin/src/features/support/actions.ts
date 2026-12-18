'use server';

import { revalidatePath } from 'next/cache';

import { must, run, str, type ActionState } from '@/lib/action';
import { audit } from '@/lib/audit';
import { requirePerm } from '@/lib/auth';
import { serviceDb } from '@/lib/supabase/service-db';

/** 1:1 문의 답변. 답하면 앱 알림함으로 알림이 간다 (support_inquiries_answered 트리거). */
export async function answerInquiry(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'support.answer');
    const id = Number(str(form, 'id'));
    const answer = str(form, 'answer');
    if (answer.length < 5) throw new Error('답변을 5자 이상 적어 주세요.');
    if (answer.length > 2000) throw new Error('답변은 2,000자까지 적을 수 있어요.');

    const db = serviceDb(admin.service);
    const before = must(await db.from('support_inquiries').select('*').eq('id', id).single());
    const after = must(
      await db.from('support_inquiries')
        .update({ status: 'answered', answer, answered_at: new Date().toISOString() })
        .eq('id', id)
        .select('*')
        .single(),
    );
    await audit({ adminId: admin.userId, service: admin.service, action: before.status === 'open' ? 'inquiry.answer' : 'inquiry.edit_answer', table: 'support_inquiries', targetId: id, before, after });
    revalidatePath(`/${admin.service}`, 'layout');
    return before.status === 'open' ? '답변을 보냈어요.' : '답변을 고쳤어요.';
  });
}
