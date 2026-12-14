/// Ключи и адреса для v2 (открытки на веб-странице).
///
/// Значения передаются при сборке и НЕ хранятся в git:
///   flutter run --dart-define-from-file=env.json
///   flutter build apk --release --dart-define-from-file=env.json
/// или по одному: --dart-define=SUPABASE_URL=... и т.д.
/// Шаблон файла — env.example.json (env.json в .gitignore).
class Env {
  Env._();

  /// Например `https://abcd1234.supabase.co` (без `/` в конце).
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Публичный anon-ключ Supabase. Не service_role!
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Адрес веб-витрины, например `https://spotnote.vercel.app`.
  static const String webBaseUrl = String.fromEnvironment('WEB_BASE_URL');

  static String _trim(String v) =>
      v.endsWith('/') ? v.substring(0, v.length - 1) : v;

  static String get supabase => _trim(supabaseUrl.trim());
  static String get web => _trim(webBaseUrl.trim());

  /// Все три значения заданы — можно публиковать открытки.
  static bool get isConfigured =>
      supabase.isNotEmpty && supabaseAnonKey.isNotEmpty && web.isNotEmpty;

  /// Каких значений не хватает (для подсказки на экране).
  static List<String> get missing => [
        if (supabase.isEmpty) 'SUPABASE_URL',
        if (supabaseAnonKey.isEmpty) 'SUPABASE_ANON_KEY',
        if (web.isEmpty) 'WEB_BASE_URL',
      ];

  /// Публичная ссылка на страницу: `WEB_BASE_URL/p/<slug>`.
  static String pageUrl(String slug) => '$web/p/$slug';
}
