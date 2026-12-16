import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../core/config/env.dart';
import '../models/page_format.dart';

/// Ошибка публикации открытки. [status] — HTTP-код (0 — нет сети/таймаут).
class PagesException implements Exception {
  PagesException(this.status, this.message);
  final int status;
  final String message;

  @override
  String toString() => 'PagesException($status): $message';
}

/// Опубликованная страница (любого формата).
class PublishedPage {
  const PublishedPage({
    required this.format,
    required this.slug,
    required this.url,
    this.imageUrl,
  });
  final PageFormat format;
  final String slug;

  /// `WEB_BASE_URL/p/<slug>` — эта ссылка пишется на метку и в QR.
  final String url;
  final String? imageUrl;
}

/// Старое имя (экран открытки до M1).
typedef PublishedCard = PublishedPage;

/// Публикация страниц v2 в Supabase через REST (без SDK).
///
/// 1. Фото → Storage, бакет `media`: `POST /storage/v1/object/media/<path>`
/// 2. Строка → таблица `pages`: `POST /rest/v1/pages`
///    поля: slug, format, title, body, image_url, data (jsonb), allow_guest_edit
///    (контракт: design/data-contract.md в vault)
///
/// Работает с anon-ключом: политики RLS для anon (insert в `pages`,
/// upload в `media`, публичное чтение) задаются в `supabase/schema.sql`.
/// Вход (auth) — следующим шагом, тогда сюда добавится токен пользователя.
class PagesService {
  PagesService._();
  static final PagesService instance = PagesService._();

  static const String bucket = 'media';
  static const String table = 'pages';
  static const Duration _timeout = Duration(seconds: 40);

  final Random _random = Random.secure();

  /// Случайный короткий slug: 8 символов [a-z0-9] (~2.8·10¹² вариантов).
  String newSlug() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(8, (_) => chars[_random.nextInt(chars.length)])
        .join();
  }

  Map<String, String> get _auth => {
        'apikey': Env.supabaseAnonKey,
        'Authorization': 'Bearer ${Env.supabaseAnonKey}',
      };

  /// Публикует открытку: загружает фото (если есть) и создаёт строку в `pages`.
  Future<PublishedPage> publishCard({
    required String title,
    required String body,
    File? image,
  }) =>
      publishPage(
          format: PageFormat.card, title: title, body: body, image: image);

  /// Общий поток «Опубликовать» для всех форматов:
  /// фото (если есть) → `media`, строка → `pages`, ссылка `WEB_BASE_URL/p/<slug>`.
  /// [data] — поля формата (Wi-Fi: ssid, password, security, hidden).
  /// `data` и `allow_guest_edit` отправляются, только если заданы, —
  /// так открытка работает и на старой схеме без этих колонок.
  Future<PublishedPage> publishPage({
    required PageFormat format,
    required String title,
    String body = '',
    File? image,
    Map<String, Object?> data = const {},
    bool allowGuestEdit = false,
  }) async {
    if (!Env.isConfigured) {
      throw PagesException(0, 'Не заданы ключи: ${Env.missing.join(', ')}');
    }

    // Фото загружаем один раз, даже если slug придётся подобрать заново.
    String? imageUrl;
    if (image != null) {
      imageUrl = await _uploadImage(image, newSlug());
    }

    // slug уникальный в таблице: при редком совпадении (409) пробуем другой.
    for (var attempt = 0; attempt < 3; attempt++) {
      final slug = newSlug();
      final status = await _insertPage({
        'slug': slug,
        'format': format.db,
        'title': title,
        if (body.isNotEmpty) 'body': body,
        if (imageUrl != null) 'image_url': imageUrl,
        if (data.isNotEmpty) 'data': data,
        if (allowGuestEdit) 'allow_guest_edit': true,
      });
      if (status == 409) continue;
      return PublishedPage(
          format: format, slug: slug, url: Env.pageUrl(slug), imageUrl: imageUrl);
    }
    throw PagesException(409, 'Не удалось подобрать свободный slug');
  }

  /// Онлайн-список (M3): страница + начальные пункты одной транзакцией —
  /// `POST /rest/v1/rpc/create_list` (контракт B1).
  /// Пустые пункты база отбрасывает, максимум 200.
  Future<PublishedPage> createList({
    required String title,
    required List<String> items,
    required bool allowGuestEdit,
  }) async {
    if (!Env.isConfigured) {
      throw PagesException(0, 'Не заданы ключи: ${Env.missing.join(', ')}');
    }
    final clean = [
      for (final i in items)
        if (i.trim().isNotEmpty) i.trim()
    ];
    if (clean.length > 200) {
      throw PagesException(0, 'Не больше 200 пунктов');
    }
    final uri = Uri.parse('${Env.supabase}/rest/v1/rpc/create_list');
    for (var attempt = 0; attempt < 3; attempt++) {
      final slug = newSlug();
      final res = await _send(
        'POST',
        uri,
        utf8.encode(jsonEncode({
          'p_title': title,
          'p_items': clean,
          'p_allow_guest_edit': allowGuestEdit,
          'p_slug': slug,
        })),
        {..._auth, 'Content-Type': 'application/json'},
      );
      if (res.status == 409) continue;
      if (res.status < 200 || res.status >= 300) {
        throw PagesException(res.status, 'Создание списка: ${res.body}');
      }
      // Ответ: [{ "id": "…", "slug": "…" }] — берём slug из базы, если есть.
      var finalSlug = slug;
      try {
        final decoded = jsonDecode(res.body);
        final row = decoded is List && decoded.isNotEmpty ? decoded.first : decoded;
        if (row is Map && row['slug'] is String) finalSlug = row['slug'] as String;
      } on FormatException {
        // тело не JSON — оставляем свой slug
      }
      return PublishedPage(
          format: PageFormat.list, slug: finalSlug, url: Env.pageUrl(finalSlug));
    }
    throw PagesException(409, 'Не удалось подобрать свободный slug');
  }

  /// Загружает фото в бакет `media`, возвращает публичную ссылку.
  Future<String> _uploadImage(File file, String name) async {
    final ext = _extension(file.path);
    final path = 'cards/$name-${DateTime.now().millisecondsSinceEpoch}.$ext';
    final uri = Uri.parse('${Env.supabase}/storage/v1/object/$bucket/$path');
    final bytes = await file.readAsBytes();

    final res = await _send('POST', uri, bytes, {
      ..._auth,
      'Content-Type': _mime(ext),
      'x-upsert': 'false',
      'cache-control': '3600',
    });
    if (res.status < 200 || res.status >= 300) {
      throw PagesException(res.status, 'Загрузка фото: ${res.body}');
    }
    return '${Env.supabase}/storage/v1/object/public/$bucket/$path';
  }

  /// Вставляет строку в `pages`. Возвращает HTTP-код (409 — slug занят).
  Future<int> _insertPage(Map<String, Object?> row) async {
    final uri = Uri.parse('${Env.supabase}/rest/v1/$table');
    final res = await _send('POST', uri, utf8.encode(jsonEncode(row)), {
      ..._auth,
      'Content-Type': 'application/json',
      'Prefer': 'return=minimal',
    });
    if (res.status == 409) return 409;
    if (res.status < 200 || res.status >= 300) {
      throw PagesException(res.status, 'Запись в pages: ${res.body}');
    }
    return res.status;
  }

  Future<({int status, String body})> _send(String method, Uri uri,
      List<int> body, Map<String, String> headers) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.openUrl(method, uri).timeout(_timeout);
      headers.forEach(req.headers.set);
      req.contentLength = body.length;
      req.add(body);
      final res = await req.close().timeout(_timeout);
      final text = await res.transform(utf8.decoder).join().timeout(_timeout);
      return (status: res.statusCode, body: text);
    } on SocketException catch (e) {
      throw PagesException(0, 'Нет сети: ${e.message}');
    } on HandshakeException catch (e) {
      throw PagesException(0, 'Ошибка HTTPS: ${e.message}');
    } on HttpException catch (e) {
      throw PagesException(0, e.message);
    } on FormatException catch (e) {
      throw PagesException(0, e.message);
    } on Exception catch (e) {
      throw PagesException(0, e.toString());
    } finally {
      client.close(force: true);
    }
  }

  String _extension(String path) {
    final dot = path.lastIndexOf('.');
    final ext = dot == -1 ? '' : path.substring(dot + 1).toLowerCase();
    const known = {'jpg', 'jpeg', 'png', 'webp', 'heic', 'gif'};
    return known.contains(ext) ? (ext == 'jpeg' ? 'jpg' : ext) : 'jpg';
  }

  String _mime(String ext) => switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        'heic' => 'image/heic',
        'gif' => 'image/gif',
        _ => 'image/jpeg',
      };
}
