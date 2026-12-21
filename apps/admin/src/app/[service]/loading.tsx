/** 메뉴를 누르면 데이터를 기다리지 않고 바로 이 틀을 보여 준다. */
export default function Loading() {
  return (
    <div role="status" aria-label="불러오는 중" className="animate-pulse">
      <div className="h-8 w-40 rounded-lg bg-surface-strong" />
      <div className="mt-3 h-4 w-64 rounded bg-surface" />
      <div className="mt-6 grid grid-cols-2 gap-3 md:grid-cols-4">
        {[0, 1, 2, 3].map((i) => <div key={i} className="h-[108px] rounded-[var(--radius-card)] bg-surface" />)}
      </div>
      <div className="mt-6 h-72 rounded-[var(--radius-card)] bg-surface" />
    </div>
  );
}
