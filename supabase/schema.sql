-- SpotNote v2 — схема базы (Спринт 2: открытка, Wi-Fi, онлайн-список).
-- Контракт данных (какие поля у каждого формата): vault → 02-projects/mobile-app/design/data-contract.md
--
-- Как применить: Supabase → SQL Editor → вставить весь файл → Run.
-- Файл можно запускать повторно: всё через IF NOT EXISTS / CREATE OR REPLACE / DROP ... IF EXISTS.
-- Существующие открытки не меняются: новые колонки получают значения по умолчанию.

-- ===========================================================================
-- 1. Случайный slug: 8 символов из [a-z0-9] без похожих (0/o, 1/l).
--    32 символа в алфавите → каждый байт делится без перекоса (256 % 32 = 0).
--    Приложение может прислать свой slug (любые [a-z0-9]{8}) — это тоже допустимо.
-- ===========================================================================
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

-- ===========================================================================
-- 2. Таблица pages (одна строка = одна страница любого формата)
-- ===========================================================================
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

-- Спринт 2: данные под формат + разрешение гостям редактировать список.
alter table public.pages add column if not exists data jsonb not null default '{}'::jsonb;
alter table public.pages add column if not exists allow_guest_edit boolean not null default false;

-- Проверка data по формату (см. data-contract.md). Неизвестные ключи не запрещаем —
-- так приложение может добавить поле раньше, чем обновится схема.
create or replace function public.page_data_is_valid(p_format text, p_data jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  -- coalesce: отсутствующий ключ даёт NULL, а CHECK пропускает NULL — поэтому явно false.
  select coalesce(
    jsonb_typeof(p_data) = 'object'
    and pg_column_size(p_data) <= 16384
    and case p_format
      when 'wifi' then
            jsonb_typeof(p_data -> 'ssid') = 'string'
        and char_length(p_data ->> 'ssid') between 1 and 32
        and coalesce(p_data ->> 'security', 'WPA') in ('WPA', 'WEP', 'nopass')
        and (p_data -> 'password' is null
             or jsonb_typeof(p_data -> 'password') = 'null'
             or (jsonb_typeof(p_data -> 'password') = 'string'
                 and char_length(p_data ->> 'password') <= 63))
        and (p_data -> 'hidden' is null or jsonb_typeof(p_data -> 'hidden') = 'boolean')
      else true
    end,
    false);
$$;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'pages_data_valid' and conrelid = 'public.pages'::regclass
  ) then
    alter table public.pages
      add constraint pages_data_valid check (public.page_data_is_valid(format, data));
  end if;
end;
$$;

-- ===========================================================================
-- 3. Таблица list_items (пункты онлайн-списка, format = 'list')
-- ===========================================================================
create table if not exists public.list_items (
  id          uuid primary key default gen_random_uuid(),
  page_id     uuid not null references public.pages (id) on delete cascade,
  text        text not null check (char_length(btrim(text)) between 1 and 300),
  done        boolean not null default false,
  author_name text check (author_name is null or char_length(author_name) <= 40),
  created_at  timestamptz not null default now()
);

create index if not exists list_items_page_id_created_at_idx
  on public.list_items (page_id, created_at);

-- Можно ли гостю менять пункты этой страницы: это список и владелец разрешил.
create or replace function public.list_is_guest_editable(p_page_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.pages p
    where p.id = p_page_id and p.format = 'list' and p.allow_guest_edit
  );
$$;

revoke all on function public.list_is_guest_editable(uuid) from public;
grant execute on function public.list_is_guest_editable(uuid) to anon, authenticated;

-- ===========================================================================
-- 4. Права ролей. Сначала забираем всё (Supabase по умолчанию даёт anon/authenticated
--    ALL на новые таблицы), потом выдаём только нужное. RLS ниже ограничивает строки.
-- ===========================================================================
grant usage on schema public to anon, authenticated;

revoke all on public.pages from anon, authenticated;
-- Колонку data напрямую НЕ отдаём: в ней пароль Wi-Fi. Иначе любой с anon-ключом
-- мог бы выгрузить все пароли запросом select * from pages. data — только через
-- get_page(slug), то есть только тому, кто знает случайный slug.
grant select (id, slug, owner_id, format, title, body, image_url, created_at, allow_guest_edit)
  on public.pages to anon, authenticated;
grant insert on public.pages to anon, authenticated;

revoke all on public.list_items from anon, authenticated;
grant select on public.list_items to anon, authenticated;
grant insert (page_id, text, done, author_name) on public.list_items to anon, authenticated;
grant update (done) on public.list_items to anon, authenticated;   -- гость только отмечает

-- ===========================================================================
-- 5. RLS
-- ===========================================================================
alter table public.pages enable row level security;
alter table public.list_items enable row level security;

-- pages: читать может любой — страница открывается по ссылке с метки без входа.
drop policy if exists "pages_select_all" on public.pages;
create policy "pages_select_all"
  on public.pages for select
  to anon, authenticated
  using (true);

-- TODO(auth): ТОЛЬКО ДЛЯ ДЕМО. Сейчас создавать страницы может аноним (без входа).
-- После входа: insert только authenticated с owner_id = auth.uid(),
-- update/delete — только владелец; anon из insert убрать.
drop policy if exists "pages_insert_demo_anon" on public.pages;
create policy "pages_insert_demo_anon"
  on public.pages for insert
  to anon, authenticated
  with check (owner_id is null);

-- list_items: читать может любой (нужно сайту и Realtime).
drop policy if exists "list_items_select_all" on public.list_items;
create policy "list_items_select_all"
  on public.list_items for select
  to anon, authenticated
  using (true);

-- Гость добавляет пункт, только если список открыт для гостей.
-- Начальные пункты владельца при создании списка — через create_list() (раздел 6),
-- поэтому без входа владелец может наполнить и закрытый список.
drop policy if exists "list_items_insert_guest" on public.list_items;
create policy "list_items_insert_guest"
  on public.list_items for insert
  to anon, authenticated
  with check (public.list_is_guest_editable(page_id));

-- Гость отмечает пункт (меняется только done — см. grant update (done)).
drop policy if exists "list_items_update_guest" on public.list_items;
create policy "list_items_update_guest"
  on public.list_items for update
  to anon, authenticated
  using (public.list_is_guest_editable(page_id))
  with check (public.list_is_guest_editable(page_id));

-- Удалять пункты пока нельзя никому, кроме service_role.
-- TODO(auth): delete/update любых полей — только владелец страницы.

-- ===========================================================================
-- 6. Функции для приложения и сайта (вызов: POST /rest/v1/rpc/<имя>)
-- ===========================================================================

-- Страница по slug ВМЕСТЕ с data (пароль Wi-Fi и т.п.). Только одна, только по точному slug.
create or replace function public.get_page(p_slug text)
returns table (
  id uuid, slug text, format text, title text, body text, image_url text,
  data jsonb, allow_guest_edit boolean, created_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.slug, p.format, p.title, p.body, p.image_url,
         p.data, p.allow_guest_edit, p.created_at
  from public.pages p
  where p.slug = p_slug;
$$;

revoke all on function public.get_page(text) from public;
grant execute on function public.get_page(text) to anon, authenticated;

-- Создать список вместе с начальными пунктами одной транзакцией.
-- p_slug — свой slug приложения (если занят → ошибка 23505 / HTTP 409, повторить с другим);
-- null → сгенерирует база. Возвращает id и slug новой страницы.
-- TODO(auth): после входа ставить owner_id = auth.uid().
create or replace function public.create_list(
  p_title            text,
  p_items            text[] default '{}',
  p_allow_guest_edit boolean default false,
  p_slug             text default null
)
returns table (id uuid, slug text)
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_id   uuid;
  v_slug text;
begin
  if coalesce(array_length(p_items, 1), 0) > 200 then
    raise exception 'too many items (max 200)' using errcode = '22023';
  end if;

  insert into public.pages (slug, format, title, allow_guest_edit)
  values (coalesce(p_slug, public.random_slug(8)), 'list', p_title, coalesce(p_allow_guest_edit, false))
  returning pages.id, pages.slug into v_id, v_slug;

  insert into public.list_items (page_id, text, created_at)
  select v_id, btrim(t.item), now() + (t.ord * interval '1 microsecond')  -- порядок пунктов = порядок в массиве
  from unnest(p_items) with ordinality as t(item, ord)
  where t.item is not null and btrim(t.item) <> '';

  return query select v_id, v_slug;
end;
$$;

revoke all on function public.create_list(text, text[], boolean, text) from public;
grant execute on function public.create_list(text, text[], boolean, text) to anon, authenticated;

-- ===========================================================================
-- 7. Realtime для list_items (сайт видит новые и отмеченные пункты сразу)
-- ===========================================================================
-- replica identity full: в событиях UPDATE/DELETE приходит вся строка (с page_id для фильтра).
alter table public.list_items replica identity full;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'list_items'
     ) then
    alter publication supabase_realtime add table public.list_items;
  end if;
end;
$$;

-- ===========================================================================
-- 8. Storage: публичный бакет media (фото открыток, до 10 МБ)
-- ===========================================================================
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

-- ===========================================================================
-- 9. Проверка (необязательно)
-- ===========================================================================
-- select * from public.get_page('<slug открытки>');
-- select * from public.create_list('Покупки', array['Хлеб', 'Молоко'], true);
-- insert into public.pages (format, title, data)
--   values ('wifi', 'Гостевой Wi-Fi', '{"ssid": "Home", "password": "12345678", "security": "WPA"}')
--   returning slug;
