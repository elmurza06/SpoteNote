-- SpotNote v2 — схема для демо (формат «открытка»).
-- Как применить: Supabase → SQL Editor → вставить весь файл → Run.
-- Файл можно запускать повторно: всё создаётся через IF NOT EXISTS / DROP ... IF EXISTS.

-- ---------------------------------------------------------------------------
-- 1. Случайный slug: 8 символов из [a-z0-9] без похожих (0/o, 1/l).
--    32 символа в алфавите → каждый байт делится без перекоса (256 % 32 = 0).
-- ---------------------------------------------------------------------------
create extension if not exists pgcrypto with schema extensions;

create or replace function public.random_slug(len int default 8)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  alphabet constant text := 'abcdefghijkmnpqrstuvwxyz23456789';
  bytes bytea := extensions.gen_random_bytes(len);
  result text := '';
begin
  for i in 0 .. len - 1 loop
    result := result || substr(alphabet, (get_byte(bytes, i) % 32) + 1, 1);
  end loop;
  return result;
end;
$$;

revoke all on function public.random_slug(int) from public;
grant execute on function public.random_slug(int) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 2. Таблица pages
-- ---------------------------------------------------------------------------
-- slug: приложение может прислать свой (8 символов [a-z0-9], любые буквы и цифры)
-- или не присылать — тогда сработает default random_slug(). Совпадение slug → 409 (unique).
-- Лимиты длины — защита базы; в приложении поля лучше ограничить сильнее (maxLength).
create table if not exists public.pages (
  id         uuid primary key default gen_random_uuid(),
  slug       text not null unique default public.random_slug(8)
             check (slug ~ '^[a-z0-9]{8}$'),
  owner_id   uuid null references auth.users (id) on delete set null,
  format     text not null default 'card'
             check (format in ('card', 'links', 'list', 'gallery', 'video', 'wifi')),
  title      text check (char_length(title) <= 500),
  body       text check (char_length(body) <= 10000),
  image_url  text check (image_url is null or image_url ~ '^https://'),
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- 3. RLS
-- ---------------------------------------------------------------------------
alter table public.pages enable row level security;

-- Читать может любой: страница открывается по ссылке с NFC-метки без входа.
drop policy if exists "pages_select_all" on public.pages;
create policy "pages_select_all"
  on public.pages for select
  to anon, authenticated
  using (true);

-- TODO(auth): ТОЛЬКО ДЛЯ ДЕМО. Сейчас вставлять может аноним (без входа).
-- Когда появится вход (email-код / Google), заменить на:
--   create policy "pages_insert_owner" on public.pages for insert
--     to authenticated with check (owner_id = auth.uid());
-- и добавить update/delete только для владельца, а anon — убрать из insert.
drop policy if exists "pages_insert_demo_anon" on public.pages;
create policy "pages_insert_demo_anon"
  on public.pages for insert
  to anon, authenticated
  with check (owner_id is null);

-- Права ролей (RLS выше ограничивает, что именно можно).
grant usage on schema public to anon, authenticated;
grant select, insert on public.pages to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 4. Storage: публичный бакет media (фото открыток, до 10 МБ)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'media', 'media', true, 10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/gif']
)
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Публичный бакет и так отдаёт файлы по public URL; политика select нужна
-- для запросов через API (например, upload с возвратом объекта).
drop policy if exists "media_select_all" on storage.objects;
create policy "media_select_all"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'media');

-- TODO(auth): ТОЛЬКО ДЛЯ ДЕМО. Загружать может аноним.
-- После входа: только authenticated и только в свою папку, например
--   with check (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text)
-- Изменение и удаление файлов сейчас не разрешены никому, кроме service_role.
drop policy if exists "media_insert_demo_anon" on storage.objects;
create policy "media_insert_demo_anon"
  on storage.objects for insert
  to anon, authenticated
  with check (bucket_id = 'media');

-- ---------------------------------------------------------------------------
-- 5. Проверка (необязательно): тестовая открытка, slug сгенерируется сам
-- ---------------------------------------------------------------------------
-- insert into public.pages (title, body) values ('С днём рождения!', 'Тестовая открытка')
--   returning slug;
