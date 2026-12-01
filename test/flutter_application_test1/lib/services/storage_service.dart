import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/item_model.dart';

/// Хранилище списков на устройстве.
///
/// Каждый список — отдельный файл, как файл на ноутбуке:
///   `<папка приложения>/SpotNote/lists/<id>.json`
///
/// NFC-метка хранит только ссылку `spotnote://list/<id>`; по ней находим файл.
/// На web (нет файловой системы) списки хранятся в shared_preferences.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const String _legacyPrefsKey = 'spotnote_lists_v1';
  static const String _webPrefsKey = 'spotnote_lists_web';

  Directory? _dir;

  /// Цепочка операций записи: файлы пишутся строго по очереди.
  Future<void> _queue = Future.value();

  Future<Directory> _listsDir() async {
    final cached = _dir;
    if (cached != null) return cached;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}SpotNote'
        '${Platform.pathSeparator}lists');
    if (!await dir.exists()) await dir.create(recursive: true);
    return _dir = dir;
  }

  File _fileFor(Directory dir, String id) =>
      File('${dir.path}${Platform.pathSeparator}${_safeName(id)}.json');

  /// ID становится именем файла — оставляем только безопасные символы.
  String _safeName(String id) => id.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  /// Путь к файлу списка (для отображения в UI / отладки).
  Future<String?> pathFor(String id) async {
    if (kIsWeb) return null;
    return _fileFor(await _listsDir(), id).path;
  }

  /// Загружает все списки. Битые файлы пропускаются, а не роняют приложение.
  Future<List<ItemList>> loadAll() async {
    if (kIsWeb) return _loadWeb();

    final dir = await _listsDir();
    final result = <ItemList>[];
    await for (final entity in dir.list()) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      try {
        final map = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
        result.add(ItemList.fromJson(map));
      } catch (e) {
        debugPrint('SpotNote: skip broken file ${entity.path}: $e');
      }
    }
    // Новые сверху, как и раньше.
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  /// Сохраняет один список в свой файл (атомарно: сначала .tmp, потом rename).
  Future<void> save(ItemList list) {
    final json = jsonEncode(list.toJson());
    return _enqueue(() async {
      if (kIsWeb) return _saveWebOne(list.id, json);
      final dir = await _listsDir();
      final file = _fileFor(dir, list.id);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(json, flush: true);
      await tmp.rename(file.path);
    });
  }

  /// Удаляет файл списка.
  Future<void> delete(String id) {
    return _enqueue(() async {
      if (kIsWeb) return _deleteWebOne(id);
      final file = _fileFor(await _listsDir(), id);
      if (await file.exists()) await file.delete();
    });
  }

  /// Списки из старой версии приложения (всё лежало одной строкой
  /// в shared_preferences). Возвращает null, если переносить нечего.
  Future<List<ItemList>?> takeLegacyLists() async {
    if (kIsWeb) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_legacyPrefsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final lists = decoded
          .map((e) => ItemList.fromJson(e as Map<String, dynamic>))
          .toList();
      for (final l in lists) {
        await save(l);
      }
      await _queue;
      await prefs.remove(_legacyPrefsKey);
      return lists;
    } catch (e) {
      debugPrint('SpotNote: legacy migration failed: $e');
      return null;
    }
  }

  Future<void> _enqueue(Future<void> Function() op) {
    final next = _queue.then((_) => op()).catchError((Object e) {
      debugPrint('SpotNote: storage error: $e');
    });
    _queue = next;
    return next;
  }

  // ── web fallback ─────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> _readWebMap() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_webPrefsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<List<ItemList>> _loadWeb() async {
    final map = await _readWebMap();
    final lists = map.values
        .map((e) => ItemList.fromJson(jsonDecode(e as String) as Map<String, dynamic>))
        .toList();
    lists.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return lists;
  }

  Future<void> _saveWebOne(String id, String json) async {
    final map = await _readWebMap();
    map[id] = json;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_webPrefsKey, jsonEncode(map));
  }

  Future<void> _deleteWebOne(String id) async {
    final map = await _readWebMap();
    map.remove(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_webPrefsKey, jsonEncode(map));
  }
}
