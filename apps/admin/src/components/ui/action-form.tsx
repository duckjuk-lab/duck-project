'use client';

import { useActionState, useRef, useState, type ReactNode } from 'react';

import type { ActionState } from '@/lib/action';
import { cn } from '@/lib/cn';

import { Button } from './button';

type Props = {
  action: (prev: ActionState, form: FormData) => Promise<ActionState>;
  children: ReactNode;
  className?: string;
  /** 있으면 보내기 전에 묻는다 ("승인할까요?"). 버튼(intent)마다 다르게 물으려면 객체로. */
  confirm?: string | Record<string, string>;
  /** 성공하면 입력을 비운다 */
  resetOnSuccess?: boolean;
};

/** 서버 액션 폼: 처리 중 표시, 결과 문구, 확인 창 */
export function ActionForm({ action, children, className, confirm, resetOnSuccess }: Props) {
  const formRef = useRef<HTMLFormElement>(null);
  const dialogRef = useRef<HTMLDialogElement>(null);
  const confirmed = useRef(false);
  const submitter = useRef<HTMLButtonElement | null>(null);
  const [question, setQuestion] = useState('');
  const [state, formAction, pending] = useActionState(async (prev: ActionState, form: FormData) => {
    const next = await action(prev, form);
    if (next?.ok && resetOnSuccess) formRef.current?.reset();
    return next;
  }, null);

  return (
    <form
      ref={formRef}
      action={formAction}
      className={className}
      onSubmit={(e) => {
        if (!confirm || confirmed.current) {
          confirmed.current = false;
          return;
        }
        const by = (e.nativeEvent as SubmitEvent).submitter;
        submitter.current = by instanceof HTMLButtonElement ? by : null;
        const q = typeof confirm === 'string' ? confirm : confirm[submitter.current?.value ?? ''];
        if (!q) return;
        e.preventDefault();
        setQuestion(q);
        dialogRef.current?.showModal();
      }}
    >
      <fieldset disabled={pending} className="contents">{children}</fieldset>
      {state && (
        <p role="status" className={cn('mt-2 text-[13px]', state.ok ? 'text-ok' : 'text-danger')}>{state.message}</p>
      )}
      {confirm && (
        <dialog ref={dialogRef} className="m-auto w-[360px] rounded-[20px] p-6 text-ink">
          <p className="text-[18px] font-bold">{question}</p>
          <div className="mt-6 flex justify-end gap-2">
            <Button type="button" variant="secondary" onClick={() => dialogRef.current?.close()}>닫기</Button>
            <Button
              type="button"
              onClick={() => {
                dialogRef.current?.close();
                confirmed.current = true;
                formRef.current?.requestSubmit(submitter.current);
              }}
            >
              네, 할게요
            </Button>
          </div>
        </dialog>
      )}
    </form>
  );
}

/** 여러 버튼 중 어떤 걸 눌렀는지 서버로 보낸다: name="intent" */
export function SubmitButton({ intent, children, variant, size = 'sm' }: { intent?: string; children: ReactNode; variant?: 'primary' | 'secondary' | 'danger'; size?: 'sm' | 'md' }) {
  return (
    <Button type="submit" name={intent ? 'intent' : undefined} value={intent} variant={variant} size={size}>
      {children}
    </Button>
  );
}
