import { cache } from "react";
import { createClient, type SupabaseClient } from "@supabase/supabase-js";

/** Строка pages, как её отдаёт get_page(slug). Контракт: vault → design/data-contract.md */
export type Page = {
  id: string | null;
  slug: string;
  format: string;
  title: string | null;
  body: string | null;
  image_url: string | null;
  data: Record<string, unknown>;
  allow_guest_edit: boolean;
  created_at: string;
};

export const SLUG_RE = /^[a-z0-9]{8}$/;

let client: SupabaseClient | null = null;

/**
 * Только https://<ref>.supabase.co, без пути. supabase-js сам дописывает /rest/v1,
 * поэтому скопированный «RESTful endpoint» (…/rest/v1/) или адрес со слэшем в конце
 * давали двойной путь и ответ «Invalid path specified in request URL».
 */
function projectOrigin(raw: string): string {
  try {
    return new URL(raw).origin;
  } catch {
    throw new Error("NEXT_PUBLIC_SUPABASE_URL — не URL (нужно https://<project-ref>.supabase.co)");
  }
}

function supabase(): SupabaseClient {
  if (client) return client;
  const rawUrl = process.env.NEXT_PUBLIC_SUPABASE_URL?.trim();
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY?.trim();
  if (!rawUrl || !key) {
    throw new Error(
      "NEXT_PUBLIC_SUPABASE_URL / NEXT_PUBLIC_SUPABASE_ANON_KEY не заданы (см. web/.env.example)",
    );
  }
  client = createClient(projectOrigin(rawUrl), key, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  return client;
}

// PostgREST: функции нет в схеме — значит, supabase/schema.sql из B1 ещё не запущен.
const FUNCTION_NOT_FOUND = "PGRST202";

/**
 * Страница по slug или null (404). Ошибка базы/сети → throw (покажется error.tsx).
 * Основной путь — rpc get_page(slug): отдаёт и data. Пока схема B1 не применена,
 * читаем колонки напрямую, как раньше (без data — она открытке не нужна).
 * cache() — один запрос на рендер (generateMetadata + page).
 */
export const getPage = cache(async (slug: string): Promise<Page | null> => {
  if (!SLUG_RE.test(slug)) return null;

  const rpc = await supabase().rpc("get_page", { p_slug: slug });
  if (!rpc.error) {
    const row = (rpc.data as Page[] | null)?.[0];
    return row ? { ...row, data: row.data ?? {}, allow_guest_edit: !!row.allow_guest_edit } : null;
  }
  if (rpc.error.code !== FUNCTION_NOT_FOUND) {
    throw new Error(`Supabase get_page: ${rpc.error.code ?? ""} ${rpc.error.message}`);
  }

  const { data, error } = await supabase()
    .from("pages")
    .select("slug, format, title, body, image_url, created_at")
    .eq("slug", slug)
    .maybeSingle();
  if (error) throw new Error(`Supabase pages: ${error.code ?? ""} ${error.message}`);
  return data ? { ...data, id: null, data: {}, allow_guest_edit: false } : null;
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

const DATE_FMT = new Intl.DateTimeFormat("ru-RU", {
  day: "numeric",
  month: "long",
  year: "numeric",
  timeZone: "Asia/Bishkek",
});

/** «16 декабря 2026» (без « г.»). */
export function formatDate(iso: string): string | null {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return null;
  return DATE_FMT.format(d).replace(/\s*г\.$/, "");
}
