import { randomUUID } from 'node:crypto';

import { ActionForm, SubmitButton } from '@/components/ui/action-form';
import { Field, Input } from '@/components/ui/field';

import { adjustPoints } from './actions';

/** 회원 ID 를 알면 바로, 모르면 입력해서 지급·차감한다 */
export function PointsForm({ service, userId }: { service: string; userId?: string }) {
  return (
    <ActionForm action={adjustPoints} resetOnSuccess className="space-y-3" confirm={{ grant: '포인트를 지급할까요?', deduct: '포인트를 차감할까요?' }}>
      <input type="hidden" name="service" value={service} />
      {/* 서버가 그릴 때 만든 키: 같은 폼을 두 번 보내도 한 번만 반영된다 */}
      <input type="hidden" name="key" value={randomUUID()} />
      {userId ? <input type="hidden" name="user_id" value={userId} /> : (
        <Field label="회원 ID"><Input name="user_id" required placeholder="회원 조회에서 복사" /></Field>
      )}
      <div className="grid grid-cols-[140px_1fr] gap-3">
        <Field label="포인트"><Input name="amount" type="number" min={1} max={100000} required /></Field>
        <Field label="사유" hint="회원 원장과 감사 로그에 남아요"><Input name="reason" required minLength={2} maxLength={200} placeholder="예: 문의 #12 광고 보상 누락" /></Field>
      </div>
      <div className="flex gap-2">
        <SubmitButton intent="grant" size="md">지급</SubmitButton>
        <SubmitButton intent="deduct" variant="danger" size="md">차감</SubmitButton>
      </div>
    </ActionForm>
  );
}
