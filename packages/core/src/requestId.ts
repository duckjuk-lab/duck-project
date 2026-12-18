/**
 * 재시도에도 같은 값을 보내는 요청 id (서버 uuid 열). 버튼을 누를 때 한 번 만든다.
 * Hermes 에 crypto.randomUUID 가 없을 수 있어 있으면 쓰고 없으면 직접 만든다 (보안 용도 아님: 중복 지급 막기용).
 */
export function newRequestId(): string {
  const c = (globalThis as { crypto?: { randomUUID?: () => string } }).crypto;
  if (c?.randomUUID) return c.randomUUID();
  const hex = (n: number) => Math.floor(Math.random() * 16 ** n).toString(16).padStart(n, '0');
  const variant = (8 + Math.floor(Math.random() * 4)).toString(16);
  return `${hex(8)}-${hex(4)}-4${hex(3)}-${variant}${hex(3)}-${hex(12)}`;
}
