
import { createBrowserClient } from '@supabase/ssr';

let client: ReturnType<typeof createBrowserClient> | undefined;

export function supabaseBrowser() {
  if (client) return client;

  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

  if (!url || !key) {
    throw new Error('Missing Supabase environment variables.');
  }

  client = createBrowserClient(url, key, {
    isSingleton: true,
    auth: {
      persistSession: true,
      autoRefreshToken: true,
    },
  });

  return client;
}
