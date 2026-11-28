import { createBrowserClient } from "@supabase/ssr";
export function createClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL || "https://wuxwxlqayralbcihfcxu.supabase.co";
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY || "sb_publishable_BtzSWzkGfHsnPqSkVwubUg_I9PcQKI3";
  if (!url || !key) throw new Error("Supabase environment variables are missing. Configure .env.local.");
  return createBrowserClient(url, key);
}
