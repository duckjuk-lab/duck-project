export function requiredEnv(name: string): string {
  const v = process.env[name];
  if (!v) throw new Error(`환경 변수 ${name} 가 없어요. apps/admin/.env.example 을 보고 .env.local 을 채워 주세요.`);
  return v;
}
