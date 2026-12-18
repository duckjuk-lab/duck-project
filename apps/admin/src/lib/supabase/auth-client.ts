'use client';

import { createBrowserClient } from '@supabase/ssr';

/** 브라우저에서는 로그인만 한다. 데이터는 서버에서만 읽고 쓴다. */
export function createAuthBrowserClient() {
  return createBrowserClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
  );
}
