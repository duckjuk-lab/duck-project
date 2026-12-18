export default function NoAccess() {
  return (
    <main className="flex min-h-dvh items-center justify-center bg-surface p-6">
      <div className="w-full max-w-[420px] rounded-[24px] bg-bg p-10">
        <h1 className="text-[22px] font-bold">아직 운영자로 등록되지 않았어요</h1>
        <p className="mt-2 text-[15px] leading-relaxed text-ink-2">대표에게 이 계정을 운영자로 추가해 달라고 말해 주세요. 추가되면 새로고침하면 돼요.</p>
        <form action="/auth/signout" method="post" className="mt-6">
          <button className="text-[14px] text-ink-2 underline">다른 계정으로 로그인</button>
        </form>
      </div>
    </main>
  );
}
