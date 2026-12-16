/**
 * Адрес и anon-ключ Supabase (NEXT_PUBLIC_* подставляются при сборке — есть и в браузере).
 * Только https://<ref>.supabase.co, без пути: supabase-js сам дописывает /rest/v1, поэтому
 * скопированный «RESTful endpoint» (…/rest/v1/) или слэш в конце давали двойной путь
 * и ответ «Invalid path specified in request URL».
 */
export function supabaseConfig(): { url: string; key: string } {
  const rawUrl = process.env.NEXT_PUBLIC_SUPABASE_URL?.trim();
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY?.trim();
  if (!rawUrl || !key) {
    throw new Error(
      "NEXT_PUBLIC_SUPABASE_URL / NEXT_PUBLIC_SUPABASE_ANON_KEY не заданы (см. web/.env.example)",
    );
  }
  let url: string;
  try {
    url = new URL(rawUrl).origin;
  } catch {
    throw new Error("NEXT_PUBLIC_SUPABASE_URL — не URL (нужно https://<project-ref>.supabase.co)");
  }
  return { url, key };
}
