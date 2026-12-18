'use server';

import { revalidatePath } from 'next/cache';

import { maybe, must, run, str, type ActionState } from '@/lib/action';
import { audit } from '@/lib/audit';
import { requirePerm } from '@/lib/auth';
import { serviceDb } from '@/lib/supabase/service-db';

// ── 오늘의 퀴즈 ─────────────────────────────────────────
/** 날짜별 문제를 넣는다. 같은 날짜·종류에 이미 있으면 바꾼다. 오늘과 지난 날짜는 이미 낸 문제라 바꾸지 않는다. */
export async function saveQuiz(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'content.edit');
    const kind = str(form, 'kind') === 'brand' ? 'brand' : 'daily';
    const showOn = str(form, 'show_on');
    const options = [1, 2, 3, 4, 5].map((i) => str(form, `option${i}`)).filter(Boolean);
    const answerIndex = Number(str(form, 'answer')) - 1;
    const health = form.get('health') === 'on';
    const row = {
      kind, show_on: showOn, category: str(form, 'category'), question: str(form, 'question'), options,
      answer_index: answerIndex, explanation: str(form, 'explanation'), source: str(form, 'source') || null, health,
    };
    if (!/^\d{4}-\d{2}-\d{2}$/.test(showOn)) throw new Error('날짜를 골라 주세요.');
    const today = new Date(Date.now() + 9 * 3600_000).toISOString().slice(0, 10);
    if (showOn <= today) throw new Error('오늘 문제는 이미 나가고 있어서, 내일 문제부터 넣을 수 있어요.');
    if (!row.question || !row.category || !row.explanation) throw new Error('분류·문제·해설을 모두 적어 주세요.');
    if (options.length < 2) throw new Error('보기를 2개 이상 적어 주세요.');
    if (!(answerIndex >= 0 && answerIndex < options.length)) throw new Error('정답 번호가 보기 안에 있어야 해요.');
    if (health && !row.source) throw new Error('건강 정보 문제는 출처가 있어야 해요.');

    const db = serviceDb(admin.service);
    const before = maybe(await db.from('quizzes').select('*').eq('kind', kind).eq('show_on', showOn).maybeSingle());
    const after = must(await db.from('quizzes').upsert(row, { onConflict: 'kind,show_on' }).select('*').single());
    await audit({ adminId: admin.userId, service: admin.service, action: before ? 'quiz.update' : 'quiz.create', table: 'quizzes', targetId: after.id, before, after });
    revalidatePath(`/${admin.service}`, 'layout');
    return `${showOn} 문제를 저장했어요.`;
  });
}

// ── 룰렛 확률 ───────────────────────────────────────────
/** 새 확률을 예약한다. DB 가 3일 뒤부터만, 합 100 만 받는다. */
export async function scheduleOdds(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'content.edit');
    const from = str(form, 'effective_from'); // YYYY-MM-DD (한국 시간 0시)
    if (!/^\d{4}-\d{2}-\d{2}$/.test(from)) throw new Error('적용 날짜를 골라 주세요.');
    const odds: { points: number; percent: number }[] = [];
    for (let i = 1; i <= 8; i++) {
      const p = str(form, `points${i}`);
      const c = str(form, `percent${i}`);
      if (!p && !c) continue;
      odds.push({ points: Number(p), percent: Number(c) });
    }
    if (odds.some((o) => !Number.isInteger(o.points) || !Number.isInteger(o.percent))) throw new Error('포인트와 확률은 정수로 적어 주세요.');
    const total = odds.reduce((a, o) => a + o.percent, 0);
    if (total !== 100) throw new Error(`확률 합이 ${total}% 예요. 100% 가 되게 맞춰 주세요.`);

    const after = must(await serviceDb(admin.service).from('roulette_odds_schedule').insert({ effective_from: `${from}T00:00:00+09:00`, odds }).select('*').single());
    await audit({ adminId: admin.userId, service: admin.service, action: 'roulette_odds.schedule', table: 'roulette_odds_schedule', targetId: after.id, after });
    revalidatePath(`/${admin.service}`, 'layout');
    return `${from} 부터 적용돼요. 확률 변경 공지도 올려 주세요.`;
  });
}

export async function cancelOdds(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'content.edit');
    const id = Number(str(form, 'id'));
    const db = serviceDb(admin.service);
    const before = must(await db.from('roulette_odds_schedule').select('*').eq('id', id).single());
    maybe(await db.from('roulette_odds_schedule').delete().eq('id', id));
    await audit({ adminId: admin.userId, service: admin.service, action: 'roulette_odds.cancel', table: 'roulette_odds_schedule', targetId: id, before });
    revalidatePath(`/${admin.service}`, 'layout');
    return '예약을 취소했어요.';
  });
}

// ── 공지 ────────────────────────────────────────────────
export async function saveNotice(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'notices.edit');
    const id = str(form, 'id');
    const kind = str(form, 'kind');
    const title = str(form, 'title');
    const body = str(form, 'body');
    const at = str(form, 'published_at'); // datetime-local (한국 시간)
    if (!['info', 'event', 'update', 'odds_change'].includes(kind)) throw new Error('종류를 골라 주세요.');
    if (title.length < 1 || title.length > 60) throw new Error('제목은 1~60자예요.');
    if (body.length < 1 || body.length > 2000) throw new Error('내용은 1~2,000자예요.');
    const row = { kind, title, body, published_at: at ? `${at}:00+09:00` : new Date().toISOString() };

    const db = serviceDb(admin.service);
    if (id) {
      const before = must(await db.from('notices').select('*').eq('id', Number(id)).single());
      const after = must(await db.from('notices').update(row).eq('id', Number(id)).select('*').single());
      await audit({ adminId: admin.userId, service: admin.service, action: 'notice.update', table: 'notices', targetId: id, before, after });
    } else {
      const after = must(await db.from('notices').insert(row).select('*').single());
      await audit({ adminId: admin.userId, service: admin.service, action: 'notice.create', table: 'notices', targetId: after.id, after });
    }
    revalidatePath(`/${admin.service}`, 'layout');
    return id ? '공지를 고쳤어요.' : '공지를 올렸어요.';
  });
}

export async function deleteNotice(_: ActionState, form: FormData): Promise<ActionState> {
  return run(async () => {
    const admin = await requirePerm(str(form, 'service'), 'notices.edit');
    const id = Number(str(form, 'id'));
    const db = serviceDb(admin.service);
    const before = must(await db.from('notices').select('*').eq('id', id).single());
    maybe(await db.from('notices').delete().eq('id', id));
    await audit({ adminId: admin.userId, service: admin.service, action: 'notice.delete', table: 'notices', targetId: id, before });
    revalidatePath(`/${admin.service}`, 'layout');
    return '공지를 내렸어요.';
  });
}
