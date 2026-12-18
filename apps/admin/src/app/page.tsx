import { redirect } from 'next/navigation';

import { requireAdmin } from '@/lib/auth';

export default async function Home() {
  const admin = await requireAdmin();
  redirect(admin.services.length > 1 ? '/all' : `/${admin.services[0]}`);
}
