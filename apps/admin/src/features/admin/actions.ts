'use server';

import { revalidatePath } from 'next/cache';

import { maybe, must, run, str, type ActionState } from '@/lib/action';
import { audit } from '@/lib/audit';
import { requirePerm } from '@/lib/auth';
import { isRole } from '@/lib/roles';
import { SERVICES } from '@/lib/services';
import { controlDb, serviceDb } from '@/lib/supabase/service-db';

/** 운영자 추가·역할 변경. 그 사람이 CMS 에 한 번 로그인해서 계정이 있어야 한다. */
export async function saveMember(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'admins.manage');
    const email = str(form, 'email').toLowerCase();
    const role = str(form, 'role');
    const services = SERVICES.map((s) => s.id).filter((id) => form.get(`svc_${id}`) === 'on');
    if (!isRole(role)) throw new Error('역할을 골라 주세요.');
    if (services.length === 0) throw new Error('맡을 서비스를 하나 이상 골라 주세요.');

    const db = controlDb();
    const found = must(await db.rpc('admin_find_users', { p_query: email })).find((u) => u.email?.toLowerCase() === email);
    if (!found) throw new Error('그 이메일로 로그인한 계정이 없어요. 먼저 CMS 로그인 화면에서 한 번 로그인해 달라고 해 주세요.');
    const { data: link } = await db.from('auth_links').select('subject').eq('user_id', found.user_id).eq('provider', 'supabase').single();
    if (!link) throw new Error('로그인 계정을 찾지 못했어요.');
    if (link.subject === admin.userId && role !== 'owner') throw new Error('내 역할은 내가 낮출 수 없어요.');

    const before = maybe(await db.from('admin_members').select('*').eq('user_id', link.subject).maybeSingle());
    const after = must(await db.from('admin_members').upsert({ user_id: link.subject, email, role, services }).select('*').single());
    await audit({ adminId: admin.userId, service: admin.service, action: before ? 'admin.update' : 'admin.add', table: 'admin_members', targetId: link.subject, before, after });
    revalidatePath('/', 'layout');
    return before ? '역할을 바꿨어요.' : '운영자를 추가했어요.';
  });
}

export async function removeMember(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'admins.manage');
    const userId = str(form, 'user_id');
    if (userId === admin.userId) throw new Error('나는 뺄 수 없어요.');
    const db = controlDb();
    const before = must(await db.from('admin_members').select('*').eq('user_id', userId).single());
    maybe(await db.from('admin_members').delete().eq('user_id', userId));
    await audit({ adminId: admin.userId, service: admin.service, action: 'admin.remove', table: 'admin_members', targetId: userId, before });
    revalidatePath('/', 'layout');
    return '운영자에서 뺐어요.';
  });
}

/** 기능 스위치 (예: redemption = 교환소 열기). 채널(all·toss·app)마다 따로 켜고 끈다. */
export async function toggleFlag(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'flags.edit');
    const key = str(form, 'key');
    const channel = str(form, 'channel');
    const enabled = str(form, 'intent') === 'on';
    if (!['all', 'toss', 'app'].includes(channel)) throw new Error('알 수 없는 채널이에요.');
    const db = serviceDb(admin.service);
    const before = must(await db.from('feature_flags').select('*').eq('key', key).eq('channel', channel).single());
    const after = must(await db.from('feature_flags').update({ enabled }).eq('key', key).eq('channel', channel).select('*').single());
    await audit({ adminId: admin.userId, service: admin.service, action: 'flag.toggle', table: 'feature_flags', targetId: `${key}:${channel}`, before, after });
    revalidatePath(`/${admin.service}`, 'layout');
    return `${key}(${channel}) 를 ${enabled ? '켰어요' : '껐어요'}.`;
  });
}

