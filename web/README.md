# SpotNote web — публичная витрина

Next.js (App Router, TypeScript). Страница открытки: `/p/<slug>` (8 символов `a-z0-9`).
Если slug не найден — 404. Данные берутся из таблицы `pages` в Supabase (anon key, только чтение).

## Локально
```bash
cd web
cp .env.example .env.local   # вписать Project URL и anon key
npm install
npm run dev                  # http://localhost:3000/p/<slug>
npm run build                # проверка сборки
```
Нужен Node.js 22+.

## База (один раз)
Supabase → SQL Editor → вставить `supabase/schema.sql` из корня репо → Run.
Появятся таблица `pages`, функция `random_slug` и публичный бакет `media`.

## Деплой на Vercel
1. Vercel → Add New → Project → Import `SpoteNote` из GitHub.
2. **Root Directory: `web`** (Framework Preset определится сам: Next.js).
3. Environment Variables (Production и Preview):
   - `NEXT_PUBLIC_SUPABASE_URL` — Supabase → Project Settings → API → Project URL
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY` — там же, ключ `anon` `public`
   - `service_role` сюда **не** добавлять.
4. Deploy. Пока ветка не слита в `master`, Vercel соберёт её как Preview.
   Чтобы постоянный адрес смотрел на эту ветку: Settings → Git → Production Branch = `agent/claude/web`
   (или слить PR в `master`).
5. Желательно: Settings → Functions → Function Region = **Frankfurt (fra1)** — рядом с базой Supabase,
   первая загрузка страницы будет быстрее.
6. Домен `https://<проект>.vercel.app` отдать приложению как `WEB_BASE_URL`:
   на метку пишется `https://<проект>.vercel.app/p/<slug>`.

## Проверка
Supabase → Table Editor → `pages` → Insert row (заполнить `title`, `body`, при желании `image_url`;
`slug` сгенерируется сам) → открыть `https://<проект>.vercel.app/p/<slug>`.

Страница кешируется на 60 секунд (`revalidate = 60`): изменения в базе появятся на сайте в течение минуты.
