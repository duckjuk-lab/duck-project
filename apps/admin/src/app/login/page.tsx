import { DevLogin } from './dev-login';
import { LoginButton } from './login-button';

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const { error } = await searchParams;
  return (
    <main className="flex min-h-dvh items-center justify-center bg-surface p-6">
      <div className="w-full max-w-[400px] rounded-[24px] bg-bg p-10">
        <h1 className="text-[24px] font-bold">운영 CMS</h1>
        <p className="mt-2 text-[15px] text-ink-2">회사 구글 계정으로 로그인해요.</p>
        <div className="mt-8"><LoginButton /></div>
        {process.env.NODE_ENV === 'development' && <DevLogin />}
        {error && <p className="mt-4 text-[13px] text-danger">로그인하지 못했어요. 다시 해 주세요.</p>}
      </div>
    </main>
  );
}
