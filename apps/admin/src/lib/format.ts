const KST = 'Asia/Seoul';

export function fmtNumber(n: number | null | undefined): string {
  return n == null ? '–' : n.toLocaleString('ko-KR');
}

export function fmtDateTime(iso: string | null | undefined): string {
  if (!iso) return '–';
  return new Intl.DateTimeFormat('ko-KR', {
    timeZone: KST, month: 'numeric', day: 'numeric', hour: '2-digit', minute: '2-digit', hour12: false,
  }).format(new Date(iso));
}

export function fmtDate(iso: string | null | undefined): string {
  if (!iso) return '–';
  return new Intl.DateTimeFormat('ko-KR', { timeZone: KST, year: 'numeric', month: 'numeric', day: 'numeric' }).format(new Date(iso));
}

/** 한국 시간 오늘 0시 (ISO) */
export function kstStartOfDay(daysAgo = 0): string {
  const now = new Date();
  const kst = new Date(now.getTime() + 9 * 3600_000);
  kst.setUTCHours(0, 0, 0, 0);
  return new Date(kst.getTime() - 9 * 3600_000 - daysAgo * 86400_000).toISOString();
}

/** 한국 시간 오늘 날짜 YYYY-MM-DD */
export function kstToday(): string {
  return new Date(Date.now() + 9 * 3600_000).toISOString().slice(0, 10);
}

export function shortId(id: string): string {
  return id.slice(0, 8);
}
