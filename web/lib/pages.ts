import { cache } from "react";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";

export type Page = {
  slug: string;
  format: string;
  title: string | null;
  body: string | null;
  image_url: string | null;
  created_at: string;
};

const SLUG_RE = /^[a-z0-9]{8}$/;

let client: SupabaseClient | null = null;

function supabase(): SupabaseClient {
  if (client) return client;
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) {
    throw new Error(
      "NEXT_PUBLIC_SUPABASE_URL / NEXT_PUBLIC_SUPABASE_ANON_KEY не заданы (см. web/.env.example)",
    );
  }
  client = createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  return client;
}

/** Страница по slug или null, если такой нет. cache() — один запрос на рендер (metadata + page). */
export const getPage = cache(async (slug: string): Promise<Page | null> => {
  if (!SLUG_RE.test(slug)) return null;
  const { data, error } = await supabase()
    .from("pages")
    .select("slug, format, title, body, image_url, created_at")
    .eq("slug", slug)
    .maybeSingle();
  if (error) throw new Error(`Supabase: ${error.message}`);
  return data;
});

/** Показываем только https-картинки. */
export function safeImageUrl(url: string | null): string | null {
  if (!url) return null;
  try {
    return new URL(url).protocol === "https:" ? url : null;
  } catch {
    return null;
  }
}
