import Link from 'next/link';

import { ActionForm, SubmitButton } from '@/components/ui/action-form';
import { Badge } from '@/components/ui/badge';
import { Card, CardTitle, Empty } from '@/components/ui/card';
import { Field, Input, Select, Textarea } from '@/components/ui/field';
import { SidePanel } from '@/components/ui/side-panel';
import { Table, Td, Th } from '@/components/ui/table';
import { must } from '@/lib/action';
import type { Admin } from '@/lib/auth';
import { fmtDateTime, kstToday } from '@/lib/format';
import { can } from '@/lib/roles';
import type { ServiceId } from '@/lib/services';
import { serviceDb } from '@/lib/supabase/service-db';

import { cancelOdds, deleteNotice, saveNotice, saveQuiz, scheduleOdds } from './actions';

type Odds = { points: number; percent: number }[];

// ── 3 활동: 퀴즈, 룰렛 확률 ─────────────────────────────
export async function ActivityTools({ service, admin, query }: { service: ServiceId; admin: Admin; query: Record<string, string | undefined> }) {
  const db = serviceDb(service);
  const today = kstToday();
  const [quizzes, odds] = await Promise.all([
    db.from('quizzes').select('id, kind, show_on, category, question, options, answer_index, explanation, source, health').gte('show_on', addDays(today, -7)).order('show_on').then(must),
    db.from('roulette_odds_schedule').select('id, effective_from, odds').order('effective_from', { ascending: false }).limit(10).then(must),
  ]);
  const edit = can(admin.role, 'content.edit');
  const base = `/${service}/activity`;
  const picked = query.quiz === 'new' ? null : quizzes.find((q) => q.id === query.quiz);
  const now = new Date().toISOString();
  const current = odds.find((o) => o.effective_from <= now);
  const upcoming = odds.filter((o) => o.effective_from > now);
  const minDate = addDays(today, 4); // 3일 공지 + 한국 시간 0시 적용

  return (
    <>
      <Card>
        <CardTitle aside={edit && <Link href={`${base}?quiz=new`} scroll={false} className="text-[14px] font-semibold text-accent">문제 넣기</Link>}>퀴즈</CardTitle>
        <p className="mb-3 text-[13px] text-ink-3">그날 문제가 없으면 가장 최근 문제를 내요. 최근 7일부터 보여 줘요.</p>
        {quizzes.length === 0 ? <Empty>넣어 둔 문제가 없어요.</Empty> : (
          <Table>
            <thead><tr><Th>날짜</Th><Th>종류</Th><Th>분류</Th><Th>문제</Th></tr></thead>
            <tbody>
              {quizzes.map((q) => (
                <tr key={q.id}>
                  <Td className="whitespace-nowrap">{q.show_on}{q.show_on === today && <span className="ml-1.5"><Badge tone="blue">오늘</Badge></span>}</Td>
                  <Td>{q.kind === 'daily' ? '오늘의 퀴즈' : '브랜드'}</Td>
                  <Td className="text-ink-2">{q.category}</Td>
                  <Td><Link prefetch={false} href={`${base}?quiz=${q.id}`} scroll={false} className="line-clamp-1 hover:text-accent">{q.question}</Link></Td>
                </tr>
              ))}
            </tbody>
          </Table>
        )}
      </Card>

      <Card className="mt-6">
        <CardTitle>룰렛 확률</CardTitle>
        <div className="grid gap-4 md:grid-cols-2">
          <div className="rounded-[var(--radius-control)] bg-bg p-4">
            <div className="text-[13px] font-semibold text-ink-3">지금 확률 · {current ? fmtDateTime(current.effective_from) : '–'} 부터</div>
            <OddsList odds={(current?.odds ?? []) as Odds} />
            {upcoming.map((u) => (
              <div key={u.id} className="mt-4 border-t border-line pt-4">
                <div className="flex items-center justify-between text-[13px] font-semibold text-ink-3">
                  <span>예약 · {fmtDateTime(u.effective_from)} 부터</span>
                  {edit && (
                    <ActionForm action={cancelOdds} confirm="이 예약을 취소할까요?">
                      <input type="hidden" name="service" value={service} />
                      <input type="hidden" name="id" value={u.id} />
                      <SubmitButton variant="danger">취소</SubmitButton>
                    </ActionForm>
                  )}
                </div>
                <OddsList odds={u.odds as Odds} />
              </div>
            ))}
          </div>
          {edit && (
            <ActionForm action={scheduleOdds} className="space-y-3 rounded-[var(--radius-control)] bg-bg p-4" confirm="새 확률을 예약할까요?">
              <input type="hidden" name="service" value={service} />
              <Field label="적용 날짜" hint="확률은 3일 전에 알리고 바꿔요. 한국 시간 0시부터 적용돼요."><Input type="date" name="effective_from" min={minDate} defaultValue={minDate} required /></Field>
              <div className="grid grid-cols-2 gap-2 text-[13px] font-semibold text-ink-3"><span>포인트</span><span>확률(%)</span></div>
              {Array.from({ length: 6 }, (_, i) => {
                const o = ((current?.odds ?? []) as Odds)[i];
                return (
                  <div key={i} className="grid grid-cols-2 gap-2">
                    <Input name={`points${i + 1}`} type="number" min={1} defaultValue={o?.points} className="h-9" aria-label={`${i + 1}번 포인트`} />
                    <Input name={`percent${i + 1}`} type="number" min={1} max={100} defaultValue={o?.percent} className="h-9" aria-label={`${i + 1}번 확률`} />
                  </div>
                );
              })}
              <SubmitButton size="md">예약하기</SubmitButton>
            </ActionForm>
          )}
        </div>
      </Card>

      {(query.quiz === 'new' || picked) && edit && (
        <SidePanel title={picked ? '문제 고치기' : '문제 넣기'} closeHref={base}>
          {picked && picked.show_on <= today ? <QuizView q={picked} /> : (
            <ActionForm action={saveQuiz} className="space-y-4">
              <input type="hidden" name="service" value={service} />
              <div className="grid grid-cols-2 gap-3">
                <Field label="날짜"><Input type="date" name="show_on" min={addDays(today, 1)} defaultValue={picked?.show_on ?? addDays(today, 1)} required /></Field>
                <Field label="종류"><Select name="kind" defaultValue={picked?.kind ?? 'daily'}><option value="daily">오늘의 퀴즈</option><option value="brand">브랜드 퀴즈</option></Select></Field>
              </div>
              <Field label="분류"><Input name="category" defaultValue={picked?.category} placeholder="예: 강아지 상식" required /></Field>
              <Field label="문제"><Textarea name="question" defaultValue={picked?.question} required className="min-h-20" /></Field>
              {[0, 1, 2, 3, 4].map((i) => (
                <Field key={i} label={`보기 ${i + 1}${i < 2 ? '' : ' (선택)'}`}><Input name={`option${i + 1}`} defaultValue={picked?.options[i]} required={i < 2} /></Field>
              ))}
              <Field label="정답 번호"><Input name="answer" type="number" min={1} max={5} defaultValue={picked ? picked.answer_index + 1 : 1} required /></Field>
              <Field label="해설"><Textarea name="explanation" defaultValue={picked?.explanation} required className="min-h-20" /></Field>
              <label className="flex items-center gap-2 text-[14px]"><input type="checkbox" name="health" defaultChecked={picked?.health} className="size-4" />건강 정보 문제예요</label>
              <Field label="출처" hint="건강 정보 문제는 꼭 적어요"><Input name="source" defaultValue={picked?.source ?? ''} /></Field>
              <SubmitButton size="md">저장</SubmitButton>
            </ActionForm>
          )}
        </SidePanel>
      )}
    </>
  );
}

function QuizView({ q }: { q: { question: string; options: string[]; answer_index: number; explanation: string } }) {
  return (
    <div className="space-y-3 text-[15px]">
      <p className="text-[13px] text-ink-3">이미 낸 문제라 바꿀 수 없어요.</p>
      <p className="font-bold">{q.question}</p>
      <ol className="space-y-1">{q.options.map((o, i) => <li key={i} className={i === q.answer_index ? 'font-semibold text-accent' : ''}>{i + 1}. {o}</li>)}</ol>
      <p className="text-ink-2">{q.explanation}</p>
    </div>
  );
}

function OddsList({ odds }: { odds: Odds }) {
  if (!odds.length) return <p className="mt-2 text-[14px] text-ink-3">없음</p>;
  const ev = odds.reduce((a, o) => a + (o.points * o.percent) / 100, 0);
  return (
    <>
      <ul className="mt-2 flex flex-wrap gap-2">
        {odds.map((o, i) => <li key={i} className="rounded-lg bg-surface px-2.5 py-1 text-[14px]"><b>{o.points}P</b> {o.percent}%</li>)}
      </ul>
      <p className="mt-2 text-[13px] text-ink-3">기대값 {ev.toFixed(2)}P</p>
    </>
  );
}

function addDays(day: string, n: number): string {
  const d = new Date(`${day}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}

// ── 7 재방문: 공지 ──────────────────────────────────────
const NOTICE_KIND: Record<string, string> = { info: '안내', event: '이벤트', update: '업데이트', odds_change: '확률 변경' };

export async function RevisitTools({ service, admin, query }: { service: ServiceId; admin: Admin; query: Record<string, string | undefined> }) {
  const notices = must(await serviceDb(service).from('notices').select('id, kind, title, body, published_at').order('published_at', { ascending: false }).limit(50));
  const edit = can(admin.role, 'notices.edit');
  const base = `/${service}/revisit`;
  const picked = query.notice === 'new' ? null : notices.find((n) => String(n.id) === query.notice);
  const now = new Date().toISOString();
  const toLocal = (iso: string) => new Date(new Date(iso).getTime() + 9 * 3600_000).toISOString().slice(0, 16);

  return (
    <>
      <Card>
        <CardTitle aside={edit && <Link href={`${base}?notice=new`} scroll={false} className="text-[14px] font-semibold text-accent">공지 쓰기</Link>}>공지</CardTitle>
        {notices.length === 0 ? <Empty>공지가 없어요.</Empty> : (
          <Table>
            <thead><tr><Th>게시</Th><Th>종류</Th><Th>제목</Th></tr></thead>
            <tbody>
              {notices.map((n) => (
                <tr key={n.id}>
                  <Td className="whitespace-nowrap text-ink-2">{fmtDateTime(n.published_at)}{n.published_at > now && <span className="ml-1.5"><Badge tone="orange">예약</Badge></span>}</Td>
                  <Td>{NOTICE_KIND[n.kind] ?? n.kind}</Td>
                  <Td><Link prefetch={false} href={`${base}?notice=${n.id}`} scroll={false} className="hover:text-accent">{n.title}</Link></Td>
                </tr>
              ))}
            </tbody>
          </Table>
        )}
      </Card>
      <Card className="mt-6">
        <CardTitle>푸시 · 배너 · 휴면 메시지</CardTitle>
        <Empty>푸시 연동 뒤에 여기서 보내고 예약해요 (3단계).</Empty>
      </Card>

      {(query.notice === 'new' || picked) && (
        <SidePanel title={picked ? '공지' : '공지 쓰기'} closeHref={base}>
          {edit ? (
            <>
              <ActionForm action={saveNotice} className="space-y-4" confirm={picked ? '공지를 고칠까요?' : '공지를 올릴까요?'}>
                <input type="hidden" name="service" value={service} />
                <input type="hidden" name="id" value={picked?.id ?? ''} />
                <Field label="종류"><Select name="kind" defaultValue={picked?.kind ?? 'info'}>{Object.entries(NOTICE_KIND).map(([k, v]) => <option key={k} value={k}>{v}</option>)}</Select></Field>
                <Field label="제목"><Input name="title" maxLength={60} defaultValue={picked?.title} required /></Field>
                <Field label="내용"><Textarea name="body" maxLength={2000} defaultValue={picked?.body} required className="min-h-48" /></Field>
                <Field label="게시 시각 (한국 시간)" hint="비우면 바로 올라가요. 미래 시각이면 그때부터 보여요."><Input type="datetime-local" name="published_at" defaultValue={picked ? toLocal(picked.published_at) : ''} /></Field>
                <SubmitButton size="md">{picked ? '고치기' : '올리기'}</SubmitButton>
              </ActionForm>
              {picked && (
                <ActionForm action={deleteNotice} className="mt-6 border-t border-line pt-6" confirm="이 공지를 내릴까요? 되돌릴 수 없어요.">
                  <input type="hidden" name="service" value={service} />
                  <input type="hidden" name="id" value={picked.id} />
                  <SubmitButton variant="danger" size="md">공지 내리기</SubmitButton>
                </ActionForm>
              )}
            </>
          ) : picked && (
            <article><h3 className="text-[17px] font-bold">{picked.title}</h3><p className="mt-3 whitespace-pre-wrap text-[15px] leading-relaxed">{picked.body}</p></article>
          )}
        </SidePanel>
      )}
    </>
  );
}
