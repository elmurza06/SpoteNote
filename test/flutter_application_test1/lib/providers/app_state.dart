import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_strings.dart';
import '../models/item_model.dart';
import '../services/storage_service.dart';

/// Состояние приложения. Данные живут в файлах на устройстве
/// (StorageService: один список = один файл), здесь — их копия в памяти для UI.
class AppState extends ChangeNotifier {
  static const String _langKey = 'spotnote_lang_en';
  static const String _seededKey = 'spotnote_seeded_v2';
  static const String _onboardingKey = 'spotnote_onboarding_done';

  final StorageService _storage = StorageService.instance;

  final List<ItemList> lists = [];
  SpotCategory? selectedCategory; // null = Все категории
  String searchQuery = '';
  bool isInitialized = false;

  /// Онбординг показывается только при первом запуске.
  bool onboardingDone = false;

  /// Геттер текущего языка для UI-хелпера tr(ru, en)
  bool get isRu => !AppStrings.isEn;

  /// Загрузка данных при старте приложения
  Future<void> init() async {
    if (isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    AppStrings.isEn = prefs.getBool(_langKey) ?? false;
    onboardingDone = prefs.getBool(_onboardingKey) ?? false;

    lists
      ..clear()
      ..addAll(await _storage.loadAll());

    if (lists.isEmpty) {
      // Перенос данных из старой версии (всё хранилось в shared_preferences).
      final legacy = await _storage.takeLegacyLists();
      if (legacy != null && legacy.isNotEmpty) {
        lists.addAll(legacy);
        await prefs.setBool(_seededKey, true);
      }
    }

    // Пример показываем только при самом первом запуске:
    // если пользователь удалил все списки, они не должны появиться снова.
    if (lists.isEmpty && !(prefs.getBool(_seededKey) ?? false)) {
      _seedDemoData();
      for (final l in lists) {
        await _storage.save(l);
      }
      await prefs.setBool(_seededKey, true);
    }

    isInitialized = true;
    notifyListeners();
  }

  /// Пример для первого запуска. Метки не привязаны —
  /// тестер сам записывает реальную метку через «Записать на NFC».
  void _seedDemoData() {
    lists.clear();
    lists.addAll([
      ItemList(
        'Выход из общаги / Dorm Exit',
        true,
        id: 'a101',
        category: SpotCategory.todo,
        icon: 'door',
        items: [
          Item('Взять пропуск студента и ключи', true),
          Item('Зарядка от ноутбука + переходник', true),
          Item('Выключить утюг и свет', true),
        ],
      ),
      ItemList(
        'Wi-Fi дома / Home Wi-Fi',
        false,
        id: 'w204',
        category: SpotCategory.wifi,
        icon: 'router',
        wifiSsid: 'MyHome_5G',
        wifiPassword: 'password123',
        items: [
          Item('Приложите телефон к метке у роутера — гости увидят пароль', false),
        ],
      ),
    ]);
  }

  // ── Сохранение ────────────────────────────────────────────────────────────

  /// Сохраняет список в его файл и обновляет UI.
  void _commit(ItemList list) {
    _storage.save(list);
    notifyListeners();
  }

  ItemList? _resolveList(Object target) {
    if (target is ItemList) return target;
    if (target is String) {
      for (final l in lists) {
        if (l.id == target) return l;
      }
    }
    return null;
  }

  ItemList? _listOfItem(Item item) {
    for (final l in lists) {
      if (l.items.contains(item)) return l;
    }
    return null;
  }

  /// Новый ID, которого точно нет среди существующих списков.
  String _uniqueId() {
    while (true) {
      final id = ItemList.generateId();
      if (!lists.any((l) => l.id == id)) return id;
    }
  }

  /// Пользователь прошёл (или пропустил) онбординг — больше не показываем.
  Future<void> completeOnboarding() async {
    onboardingDone = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }

  /// Переключение языка RU <-> EN
  Future<void> toggleLanguage() async {
    AppStrings.isEn = !AppStrings.isEn;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_langKey, AppStrings.isEn);
    notifyListeners();
  }

  /// Отфильтрованные списки для главного экрана (поиск + категория)
  List<ItemList> get filteredLists {
    return lists.where((list) {
      final matchesCategory =
          selectedCategory == null || list.category == selectedCategory;
      final q = searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          list.name.toLowerCase().contains(q) ||
          list.spotAddress.toLowerCase().contains(q) ||
          (list.nfcTagLabel?.toLowerCase().contains(q) ?? false) ||
          (list.wifiSsid?.toLowerCase().contains(q) ?? false);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void setCategoryFilter(SpotCategory? category) {
    selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  /// Поиск списка по ссылке с NFC-метки (`spotnote://list/<id>`, старый `spot://…` или id).
  ItemList? findBySpotAddress(String address) {
    final id = ItemList.idFromLink(address);
    if (id == null) return null;
    for (final list in lists) {
      if (list.id.toLowerCase() == id) return list;
    }
    return null;
  }

  /// Все списки, привязанные к NFC-меткам (для симулятора касания на эмуляторе)
  List<ItemList> get nfcLinkedLists =>
      lists.where((l) => l.isNfcLinked).toList();

  /// Создаёт список и возвращает его (чтобы сразу открыть).
  ItemList addList(
    String name,
    Object categoryOrBool, {
    SpotCategory? category,
    String? wifiSsid,
    String? wifiPassword,
    String? icon,
  }) {
    final SpotCategory resolvedCat;
    if (category != null) {
      resolvedCat = category;
    } else if (categoryOrBool is SpotCategory) {
      resolvedCat = categoryOrBool;
    } else if (categoryOrBool is bool) {
      resolvedCat = categoryOrBool ? SpotCategory.todo : SpotCategory.note;
    } else {
      resolvedCat = SpotCategory.todo;
    }

    final list = ItemList(
      name,
      resolvedCat == SpotCategory.todo,
      id: _uniqueId(),
      category: resolvedCat,
      wifiSsid: wifiSsid,
      wifiPassword: wifiPassword,
      icon: icon,
    );
    lists.insert(0, list);
    _commit(list);
    return list;
  }

  /// Пункты [itemIds] становятся задачами с галочкой (isTodo = true)
  /// или обычными пунктами без галочки (isTodo = false).
  /// Нужно после смены типа списка «Список» ↔ «To-Do».
  void setItemsTodo(Object listOrId, Iterable<String> itemIds, bool isTodo) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    final ids = itemIds.toSet();
    for (final item in list.items) {
      if (!ids.contains(item.id)) continue;
      item.isTodo = isTodo;
      if (!isTodo) item.done = false;
    }
    _commit(list);
  }

  void renameList(
    Object listOrId,
    String name, {
    SpotCategory? category,
    String? wifiSsid,
    String? wifiPassword,
    String? icon,
  }) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    list.name = name;
    if (category != null) list.category = category;
    if (wifiSsid != null) list.wifiSsid = wifiSsid;
    if (wifiPassword != null) list.wifiPassword = wifiPassword;
    if (icon != null) list.icon = icon;
    _commit(list);
  }

  void updateWifiCredentials(
    Object listOrId, {
    required String ssid,
    required String password,
  }) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    list.wifiSsid = ssid;
    list.wifiPassword = password;
    _commit(list);
  }

  void deleteList(Object listOrId) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    lists.remove(list);
    _storage.delete(list.id);
    notifyListeners();
  }

  /// Метка записана: запоминаем, что список к ней привязан.
  void bindNfcTag(Object listOrId, [String? tagLabel]) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    list.isNfcLinked = true;
    list.nfcTagLabel = (tagLabel != null && tagLabel.isNotEmpty)
        ? tagLabel
        : 'NFC · ${list.id.toUpperCase()}';
    _commit(list);
  }

  /// Отвязка только в приложении: ссылка на самой метке остаётся,
  /// но, пока список существует, она продолжит его открывать.
  void unbindNfcTag(Object listOrId) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    list.isNfcLinked = false;
    list.nfcTagLabel = null;
    _commit(list);
  }

  /// Импорт общего списка (функция Share List).
  ///
  /// ID списка сохраняется — он записан на NFC-метке, поэтому метка
  /// открывает этот список на всех телефонах, куда им поделились.
  /// Если список с таким ID уже есть (поделились повторно) — он обновляется.
  /// Возвращает null, если код неверный, иначе — был ли список обновлён.
  ImportResult? importSharedListDetailed(String shareCode) {
    final imported = ItemList.importFromShareCode(shareCode);
    if (imported == null || imported.id.trim().isEmpty) return null;

    final index = lists.indexWhere((l) => l.id == imported.id);
    if (index >= 0) {
      lists[index] = imported;
      _commit(imported);
      return ImportResult(imported, updated: true);
    }
    lists.insert(0, imported);
    _commit(imported);
    return ImportResult(imported, updated: false);
  }

  bool importSharedList(String shareCode) =>
      importSharedListDetailed(shareCode) != null;

  void addItem(Object listOrId, String text, [bool? isTodoOverride]) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    final isTodo = isTodoOverride ?? (list.category == SpotCategory.todo);
    list.items.add(Item(text, isTodo));
    _commit(list);
  }

  void editItem(Object listOrItem, Object itemIdOrText, [String? maybeText]) {
    if (listOrItem is Item && itemIdOrText is String) {
      listOrItem.text = itemIdOrText;
      final parent = _listOfItem(listOrItem);
      if (parent != null) _storage.save(parent);
      notifyListeners();
      return;
    }
    final list = _resolveList(listOrItem);
    if (list == null || maybeText == null) return;
    for (final item in list.items) {
      if (item.id == itemIdOrText) {
        item.text = maybeText;
        break;
      }
    }
    _commit(list);
  }

  void deleteItem(Object listOrId, Object itemOrId) {
    final list = _resolveList(listOrId);
    if (list == null) return;
    if (itemOrId is Item) {
      list.items.remove(itemOrId);
    } else if (itemOrId is String) {
      list.items.removeWhere((e) => e.id == itemOrId);
    }
    _commit(list);
  }

  void toggleItem(Object listOrItem, [String? itemId]) {
    if (listOrItem is Item) {
      listOrItem.done = !listOrItem.done;
      final parent = _listOfItem(listOrItem);
      if (parent != null) _storage.save(parent);
      notifyListeners();
      return;
    }
    final list = _resolveList(listOrItem);
    if (list == null || itemId == null) return;
    for (final item in list.items) {
      if (item.id == itemId) {
        item.done = !item.done;
        break;
      }
    }
    _commit(list);
  }
}

final appState = AppState();

/// Результат импорта общего списка.
class ImportResult {
  ImportResult(this.list, {required this.updated});
  final ItemList list;

  /// true — список с таким ID уже был и его обновили.
  final bool updated;
}
