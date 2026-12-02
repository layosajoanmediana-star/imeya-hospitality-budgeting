import { createBrowserClient } from '@supabase/ssr';
export function supabaseBrowser() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;
  if (!url || !key) throw new Error('Missing Supabase environment variables. Copy .env.example to .env.local and configure the project.');
  return createBrowserClient(url, key);
}
