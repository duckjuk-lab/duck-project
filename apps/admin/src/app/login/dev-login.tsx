'use client';

import { useRouter } from 'next/navigation';
import { useState } from 'react';

import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/field';
import { createAuthBrowserClient } from '@/lib/supabase/auth-client';

/** 로컬 개발 전용: 로컬 Supabase 의 테스트 계정으로 로그인한다. 배포 빌드에는 나오지 않는다. */
export function DevLogin() {
  const router = useRouter();
  const [error, setError] = useState('');
  return (
    <form
      className="mt-6 space-y-2 border-t border-line pt-6"
      onSubmit={async (e) => {
        e.preventDefault();
        const f = new FormData(e.currentTarget);
        const { error: err } = await createAuthBrowserClient().auth.signInWithPassword({
          email: String(f.get('email')),
          password: String(f.get('password')),
        });
        if (err) setError(err.message);
        else router.replace('/');
      }}
    >
      <p className="text-[12px] font-semibold text-ink-3">로컬 개발용 로그인</p>
      <Input name="email" type="email" placeholder="이메일" required />
      <Input name="password" type="password" placeholder="비밀번호" required />
      <Button type="submit" variant="secondary" className="w-full">로그인</Button>
      {error && <p className="text-[13px] text-danger">{error}</p>}
    </form>
  );
}
