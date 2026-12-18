'use client';

import { useState } from 'react';

import { Button } from '@/components/ui/button';
import { createAuthBrowserClient } from '@/lib/supabase/auth-client';

export function LoginButton() {
  const [busy, setBusy] = useState(false);
  return (
    <Button
      className="w-full"
      disabled={busy}
      onClick={async () => {
        setBusy(true);
        await createAuthBrowserClient().auth.signInWithOAuth({
          provider: 'google',
          options: { redirectTo: `${location.origin}/auth/callback` },
        });
      }}
    >
      {busy ? '구글로 이동하는 중…' : '구글로 로그인'}
    </Button>
  );
}
