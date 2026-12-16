# SpotNote — контекст для всех ИИ-агентов

Этот файл читает любой агент (Claude, Gemini, Codex, Cursor, Antigravity) перед работой. Здесь только главное.

## Что это (v2)
**Приложение — пульт, веб — витрина, NFC-метка — дверь.**
Автор в приложении (Flutter, Android) создаёт страницу — сейчас формат «открытка»: фото + заголовок + текст.
Страница сохраняется в Supabase, на NFC-метку (и в QR) пишется ссылка `https://<домен>/p/<slug>`.
Гость прикладывает **любой** телефон (iPhone тоже, без приложения) — в браузере открывается страница.

Стек: Supabase (Postgres + Storage, позже Auth) · Next.js на Vercel · Flutter 3.47.5 / Dart 3.13.4.
v1 (списки, хранящиеся на телефоне, ссылка `spotnote://list/<id>` на метке) — код в `test/flutter_application_test1/`.

## Структура репо
| Папка | Что | Ветка |
|---|---|---|
| `web/` | публичная витрина: Next.js (App Router, TS), `/p/[slug]` | `agent/claude/web` |
| `supabase/` | `schema.sql`: таблица `pages`, RLS, бакет `media` | `agent/claude/web` |
| `test/flutter_application_test1/` | мобильное приложение (Flutter, Android) | `agent/claude/app` |
| `AGENTS.md`, `CLAUDE.md` | правила для агентов | — |

Позже (не сейчас): монорепо `app/` `web/` `supabase/` — переносить приложение в `app/` только по отдельной задаче.

## Правила
1. **Каждый агент работает в своей ветке и своей папке.** Чужие папки не трогать: веб-агент не правит `test/`, агент приложения не правит `web/` и `supabase/`.
2. Ветки: `agent/<агент>/<трек>` от `master`. В `master` — только через PR, сливает человек.
3. **Секреты не коммитить**: `.env`, `.env.local`, ключи, `service_role`, пароль БД, keystore. В репо — только `.env.example` с заглушками. `anon` ключ Supabase публичный, но в git его тоже не кладём.
4. Перед PR сборка должна проходить: `web/` — `npm run build`; приложение — `flutter analyze` без ошибок.
5. Схему базы меняем только в `supabase/schema.sql` (файл можно запускать повторно), не руками в Supabase без записи в файл.
6. Демо пока **без входа**: вставка в `pages` и загрузка в `media` разрешены анониму. Места под вход помечены `TODO(auth)`.
7. Важные решения — в `test/flutter_application_test1/docs/progress/decisions.md` (что решили и почему).

## Приложение (Flutter) — технические правила
- Состояние: один `AppState extends ChangeNotifier` + `ListenableBuilder`, без Riverpod/Bloc.
- NFC: Kotlin в `MainActivity.kt` (platform channel `spotnote/nfc`), обёртка `lib/services/nfc_service.dart`. Пакеты nfc_manager не используем.
- UI: дизайн-система «Young honey» — монохромный тёмный стиль iOS, карточки радиус 22, цвета только из `AppColors`, готовые виджеты в `lib/widgets/app_widgets.dart`. Подробнее: `test/flutter_application_test1/docs/spotnote_master_plan.md` (раздел 3; палитра там устарела).
- Пустые файлы-заглушки (`login_screen.dart`, `api_service.dart` и т.п.) не удалять.
- Отчёт о задаче: `test/flutter_application_test1/docs/progress/REPORT_<номер>_<агент>.md`.

## Документы (Obsidian vault владельца, папка `02-projects/mobile-app/`)
- `STATUS.md` — где мы сейчас, план до демо
- `sprint-demo.md` — текущий спринт: минимальное демо «открытка»
- `architecture-v2.md` — архитектура и принятые решения
- `concept-v2.md` — концепт v2
- `tasks.md` — задачи, исполнители, ветки, статусы
На сервере homelab vault лежит в `~/vault`. В репо документы v1: `test/flutter_application_test1/docs/`.

Отвечать владельцу — на русском.
