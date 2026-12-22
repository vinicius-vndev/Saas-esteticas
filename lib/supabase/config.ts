export function supabaseConfig() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY;

  if (!url || !key?.startsWith("sb_publishable_")) {
    throw new Error("Configure a URL e a chave publicável do Supabase em .env.local.");
  }

  return { url, key };
}
