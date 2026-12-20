# SpotNote

**Tap a tag, open a page.** SpotNote turns an NFC tag or a QR code into a "door" to a small web page.
The author creates the page in an Android app; guests open it in any browser, with no app and no account, iPhones included.

> App = the remote (creates pages) · Website = the showcase (shows pages) · NFC tag / QR = the door (the link)

- **Live site:** https://spote-note.vercel.app
- **Course:** Mobile App Development + Software Engineering 2 (final project)
- **Author:** Elmyrza Akmatkulov

## Formats

| Format | What the author fills in | What the guest sees |
|---|---|---|
| **Card** | photo, title, message | a greeting card with the photo |
| **Wi-Fi** | network name, password | password with a "Copy" button + Wi-Fi QR code (iPhone camera can join from it) |
| **Live list** | title, items | a shared checklist: guests add and check items, everyone sees changes in real time |

## How it works

```
Android app (Flutter)
   │  1. photo → Supabase Storage (bucket "media")
   │  2. page  → Supabase Postgres (table "pages") → short slug
   ▼
https://spote-note.vercel.app/p/<slug>   ← written to the NFC tag / shown as a QR code
   ▲
Guest's phone (any browser) → Next.js on Vercel reads the page from Supabase
                              (live lists update through Supabase Realtime)
```

The app and the website never talk to each other directly; they share one Supabase database.

## Repository layout

| Folder | What is inside |
|---|---|
| `test/flutter_application_test1/` | Android app (Flutter + Kotlin for NFC) |
| `web/` | public website (Next.js, App Router, TypeScript), see [web/README.md](web/README.md) |
| `supabase/schema.sql` | database schema: tables, RLS policies, RPC functions, storage bucket |
| `AGENTS.md`, `CLAUDE.md` | rules for the AI agents that helped build the project |

## Tech stack

- **App:** Flutter (Dart), native Kotlin for NFC via `MethodChannel`
- **State:** `ChangeNotifier` (AppState, ThemeProvider) + `setState`
- **Backend:** Supabase: PostgreSQL with Row Level Security, Storage, Realtime, RPC (called through the REST API)
- **Website:** Next.js on Vercel
- **Local storage:** `shared_preferences`, local files via `path_provider` (offline lists from v1)
- **Packages:** `image_picker`, `qr_flutter`, `path_provider`, `shared_preferences`, `flutter_native_splash`

## Run it

### Database (once)
Supabase → SQL Editor → paste `supabase/schema.sql` → Run.

### App
Create `test/flutter_application_test1/env.json` (it is git-ignored, never commit keys):

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_ANON_KEY": "<publishable / anon key>",
  "WEB_BASE_URL": "https://spote-note.vercel.app"
}
```

```bash
cd test/flutter_application_test1
flutter pub get
flutter run --dart-define-from-file=env.json
# release APK:
flutter build apk --release --split-per-abi --dart-define-from-file=env.json
# → build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

Writing NFC tags needs an Android phone with NFC; without NFC use the QR code.

### Website
```bash
cd web
cp .env.example .env.local   # NEXT_PUBLIC_SUPABASE_URL, NEXT_PUBLIC_SUPABASE_ANON_KEY
npm install
npm run dev                  # http://localhost:3000/p/<slug>
```

## Project history

- **v1:** an Android-only app where a list was bound to an NFC tag. Tests with real users rejected the hypotheses: guests had to install the app, iPhones were left out, and data lived only on one phone.
- **v2 (this version):** the page moved to the web. Guests need nothing but a browser, so any phone can open a tag.

## Known limitations / next steps

- No sign-in yet: pages are published without an account, so they cannot be edited or deleted after publishing. Next: Google / email sign-in and a "My pages" screen.
- iPhone cannot join Wi-Fi automatically from a web page, so the Wi-Fi page shows the password and a Wi-Fi QR code.
- The release APK is signed with a debug key (not ready for Google Play).
- Planned formats: social links, gallery, video; tap statistics for the author.
