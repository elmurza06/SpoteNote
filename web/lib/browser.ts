"use client";

import { createClient, type SupabaseClient } from "@supabase/supabase-js";
import { supabaseConfig } from "./config";

let client: SupabaseClient | null = null;

/** Клиент Supabase в браузере гостя: вставка/отметка пунктов и Realtime. Сессий нет (без входа). */
export function browserSupabase(): SupabaseClient {
  if (client) return client;
  const { url, key } = supabaseConfig();
  client = createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
  });
  return client;
}
