import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../models/item_model.dart';
import '../../providers/app_state.dart';
import '../../services/nfc_service.dart';
import '../../widgets/app_widgets.dart';
import '../../models/page_format.dart';
import '../card/new_card_screen.dart';
import '../list_detail/list_screen.dart';
import '../pages/format_picker_sheet.dart';
import '../wifi/new_wifi_screen.dart';

/// Алиас для совместимости с main.dart
typedef HomePage = HomeScreen;

/// Результат шторки создания / редактирования списка.
typedef ListDraft = ({
  String name,
  SpotCategory category,
  String? ssid,
  String? password,
  String icon,
});

/// Открывает шторку создания (initial == null) или редактирования списка.
Future<ListDraft?> showListEditorSheet(BuildContext context,
    {ItemList? initial}) {
  return showSpotSheet<ListDraft>(
    context,
    builder: (_) => _ListEditorSheet(initial: initial),
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  StreamSubscription<String?>? _nfcSub;

  @override
  void initState() {
    super.initState();
    // Касание метки, пока приложение открыто.
    _nfcSub = NfcService.instance.taps.listen(_handleNfcTap);
    // Приложение открыли касанием метки — сразу открываем нужный список.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final link = await NfcService.instance.takeInitialLink();
      if (link != null && mounted) _handleNfcTap(link);
    });
  }

  @override
  void dispose() {
    _nfcSub?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  void _openList(ItemList list) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ListScreen(list: list)),
    );
  }

  Future<void> _createList() async {
    final result = await showListEditorSheet(context);
    if (result == null || !mounted) return;
    final created = appState.addList(
      result.name,
      result.category,
      category: result.category,
      wifiSsid: result.ssid,
      wifiPassword: result.password,
      icon: result.icon,
    );
    // Сразу открываем новый список — можно добавлять пункты.
    _openList(created);
    showSpotSnack(
      context,
      tr('Список «${result.name}» создан', 'List “${result.name}” created'),
      kind: SpotSnackKind.success,
    );
  }

  /// v2: выбрать формат страницы → свой редактор → общий поток
  /// «Опубликовать → метка / QR» (см. PublishedPageView).
  Future<void> _createPage() async {
    final format = await showFormatPicker(context);
    if (format == null || !mounted) return;
    final Widget editor = switch (format) {
      PageFormat.card => const NewCardScreen(),
      PageFormat.wifi => const NewWifiScreen(),
      // M3: свой редактор. Пока недоступен в шторке выбора.
      PageFormat.list => const NewCardScreen(),
    };
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => editor),
    );
  }

  Future<void> _editList(ItemList list) async {
    final result = await showListEditorSheet(context, initial: list);
    if (result == null || !mounted) return;
    final oldCategory = list.category;
    appState.renameList(
      list.id,
      result.name,
      category: result.category,
      wifiSsid: result.ssid,
      wifiPassword: result.password,
      icon: result.icon,
    );
    if (oldCategory != result.category && mounted) {
      await offerItemTypeConversion(context, list);
    }
  }

  Future<void> _deleteList(ItemList list) async {
    final ok = await showConfirmSheet(
      context,
      title: tr('Удалить «${list.name}»?', 'Delete “${list.name}”?'),
      message: tr('Список и все его пункты будут удалены безвозвратно.',
          'The list and all its items will be permanently deleted.'),
      confirmLabel: tr('Удалить', 'Delete'),
      destructive: true,
    );
    if (ok && mounted) {
      appState.deleteList(list.id);
      showSpotSnack(context, tr('Список удалён', 'List deleted'));
    }
  }

  /// Меню по долгому нажатию на карточку (как Edit / Archive / Delete на макете).
  Future<void> _showListMenu(BuildContext anchor, ItemList list) async {
    HapticFeedback.mediumImpact();
    final action = await showSpotMenu<String>(
      anchor,
      items: [
        SpotMenuItem(
          value: 'edit',
          label: tr('Изменить', 'Edit'),
          icon: Icons.edit_rounded,
        ),
        SpotMenuItem(
          value: 'share',
          label: tr('Поделиться', 'Share'),
          icon: Icons.ios_share_rounded,
        ),
        SpotMenuItem(
          value: 'delete',
          label: tr('Удалить', 'Delete'),
          icon: Icons.delete_rounded,
          destructive: true,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'edit':
        await _editList(list);
      case 'share':
        await showShareSheet(context,
            code: list.exportShareCode(), title: list.name);
      case 'delete':
        await _deleteList(list);
    }
  }

  /// Меню «…» в шапке: создание, импорт, симуляция NFC, язык.
  Future<void> _showMoreMenu(BuildContext anchor) async {
    final action = await showSpotMenu<String>(
      anchor,
      items: [
        SpotMenuItem(
          value: 'new',
          label: tr('Новый список', 'New list'),
          subtitle: tr('Создать и привязать к метке', 'Create and link a tag'),
          icon: Icons.add_box_rounded,
        ),
        SpotMenuItem(
          value: 'page',
          label: tr('Новая страница', 'New page'),
          subtitle: tr('Открытка, Wi-Fi, список — по метке или QR',
              'Card, Wi-Fi, list — via tag or QR'),
          icon: Icons.card_giftcard_rounded,
        ),
        SpotMenuItem(
          value: 'import',
          label: tr('Импорт по коду', 'Import by code'),
          subtitle: tr('Список от другого человека', 'A list from someone else'),
          icon: Icons.download_rounded,
        ),
        SpotMenuItem(
          value: 'nfc',
          label: tr('Симуляция NFC', 'Simulate NFC'),
          subtitle: tr('Для эмулятора без NFC', 'For emulators without NFC'),
          icon: Icons.nfc_rounded,
        ),
        SpotMenuItem(
          value: 'lang',
          label: appState.isRu ? 'English' : 'Русский',
          icon: Icons.translate_rounded,
        ),
      ],
    );
    if (!mounted) return;
    switch (action) {
      case 'new':
        await _createList();
      case 'page':
        await _createPage();
      case 'import':
        await _importByCode();
      case 'nfc':
        await _openNfcSimulator();
      case 'lang':
        await appState.toggleLanguage();
    }
  }

  /// Метка указывает на несуществующий список: выбрать список и записать метку заново.
  Future<void> _rewriteTag() async {
    if (!mounted) return;
    if (appState.lists.isEmpty) {
      showSpotSnack(context,
          tr('Сначала создайте список', 'Create a list first'),
          kind: SpotSnackKind.error);
      return;
    }
    final list = await showSpotSheet<ItemList>(
      context,
      builder: (_) => const _PickListSheet(),
    );
    if (list == null || !mounted) return;
    final label = await showNfcWriteSheet(context, address: list.spotAddress);
    if (label == null || !mounted) return;
    appState.bindNfcTag(list.id, label);
    showSpotSnack(
      context,
      tr('Метка записана для «${list.name}»', 'Tag written for “${list.name}”'),
      kind: SpotSnackKind.success,
      icon: Icons.nfc_rounded,
    );
    _openList(list);
  }

  Future<void> _importByCode() async {
    final code = await showSpotSheet<String>(
      context,
      builder: (_) => const _ImportSheet(),
    );
    if (code == null || !mounted) return;
    final result = appState.importSharedListDetailed(code);
    if (result == null) {
      showSpotSnack(
        context,
        tr('Неверный код — не удалось импортировать',
            'Invalid code — import failed'),
        kind: SpotSnackKind.error,
      );
      return;
    }
    final name = result.list.name;
    showSpotSnack(
      context,
      result.updated
          ? tr('Список «$name» обновлён', 'List “$name” updated')
          : tr('Список «$name» добавлен — его метка работает и здесь',
              'List “$name” added — its tag works here too'),
      kind: SpotSnackKind.success,
    );
  }

  Future<void> _openNfcSimulator() async {
    final address = await showSpotSheet<String>(
      context,
      builder: (_) => const _NfcSimSheet(),
    );
    if (address == null || !mounted) return;
    _handleNfcTap(address);
  }

  void _handleNfcTap(String? raw) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);

    // v2: на метке веб-ссылка (открытка) — открываем её в браузере.
    final trimmed = raw?.trim() ?? '';
    if (trimmed.startsWith('https://') || trimmed.startsWith('http://')) {
      NfcService.instance.openUrl(trimmed);
      return;
    }

    if (raw == null || ItemList.idFromLink(raw) == null) {
      showSpotSnackOn(
        messenger,
        tr('Это не метка SpotNote. Откройте список и нажмите «Записать на NFC».',
            'Not a SpotNote tag. Open a list and tap “Write to NFC”.'),
        kind: SpotSnackKind.error,
      );
      return;
    }

    final address = raw.trim();
    final target = appState.findBySpotAddress(address);

    if (target == null) {
      showSpotSnackOn(
        messenger,
        tr('Списка с этой метки нет на телефоне — возможно, он удалён или им ещё не поделились.',
            'The list from this tag is not on this phone — maybe deleted or not shared yet.'),
        kind: SpotSnackKind.error,
        actionLabel: tr('Переписать метку', 'Rewrite tag'),
        onAction: _rewriteTag,
      );
      return;
    }

    HapticFeedback.mediumImpact();
    // Закрываем всё открытое поверх главного экрана, чтобы не копить экраны.
    Navigator.of(context).popUntil((route) => route.isFirst);
    _openList(target);
    showSpotSnackOn(
      messenger,
      tr('NFC-метка считана: «${target.name}»',
          'NFC tag read: “${target.name}”'),
      kind: SpotSnackKind.success,
      icon: Icons.nfc_rounded,
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final lists = appState.filteredLists;
        final bottomInset = MediaQuery.paddingOf(context).bottom;
        final total = appState.lists.length;
        final linked = appState.nfcLinkedLists.length;

        return Scaffold(
          backgroundColor: AppColors.kBg,
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    // Шапка: круглые кнопки справа
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            kScreenPadding, 8, kScreenPadding, 0),
                        child: Row(
                          children: [
                            const Spacer(),
                            CircleButton(
                              icon: Icons.add_rounded,
                              tooltip: tr('Новый список', 'New list'),
                              onPressed: _createList,
                            ),
                            const SizedBox(width: 12),
                            Builder(
                              builder: (btn) => CircleButton(
                                icon: Icons.more_horiz_rounded,
                                tooltip: tr('Ещё', 'More'),
                                onPressed: () => _showMoreMenu(btn),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Крупный заголовок
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                            kScreenPadding, 18, kScreenPadding, 0),
                        child: LargeTitle(
                          'SpotNote',
                          subtitle: total == 0
                              ? null
                              : tr(
                                  'Списков: $total · на метках: $linked',
                                  'Lists: $total · on tags: $linked',
                                ),
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(child: _CategoryChips()),
                    if (lists.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 100),
                          child: total == 0
                              ? EmptyState(
                                  icon: Icons.nfc_rounded,
                                  title: tr('Пока нет списков',
                                      'No lists yet'),
                                  subtitle: tr(
                                      'Нажмите «+», создайте список и запишите его на NFC-метку',
                                      'Tap “+”, create a list and write it to an NFC tag'),
                                )
                              : EmptyState(
                                  icon: Icons.search_off_rounded,
                                  title: tr('Ничего не найдено',
                                      'Nothing found'),
                                  subtitle: tr(
                                      'Измените запрос или фильтр',
                                      'Change the search or filter'),
                                ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                            kScreenPadding, 4, kScreenPadding, 110 + bottomInset),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            childAspectRatio: 0.82,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final list = lists[i];
                              return _ListCard(
                                key: ValueKey('list_${list.id}'),
                                list: list,
                                onOpen: () => _openList(list),
                                onMenu: (anchor) => _showListMenu(anchor, list),
                              );
                            },
                            childCount: lists.length,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Поиск-пилюля внизу экрана
              Positioned(
                left: kScreenPadding,
                right: kScreenPadding,
                bottom: 12 + bottomInset,
                child: SpotSearchBar(
                  controller: _searchCtrl,
                  hint: tr('Поиск', 'Search'),
                  onChanged: appState.setSearchQuery,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Фильтр по категориям
// ─────────────────────────────────────────────────────────────────────────────

class _CategoryChips extends StatelessWidget {
  const _CategoryChips();

  @override
  Widget build(BuildContext context) {
    final options = <(SpotCategory?, String)>[
      (null, tr('Все', 'All')),
      (SpotCategory.todo, 'To-Do'),
      (SpotCategory.note, tr('Списки', 'Lists')),
      (SpotCategory.wifi, 'Wi-Fi'),
    ];
    final selected = appState.selectedCategory;

    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(kScreenPadding, 18, kScreenPadding, 14),
        itemCount: options.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (cat, label) = options[i];
          final isSelected = selected == cat;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              appState.setCategoryFilter(cat);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.kAccentBright : AppColors.kCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.kAccentBright : AppColors.kBorder,
                  width: 1,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? AppColors.kBg : AppColors.kDim,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Карточка списка в сетке
// ─────────────────────────────────────────────────────────────────────────────

class _ListCard extends StatelessWidget {
  const _ListCard({
    super.key,
    required this.list,
    required this.onOpen,
    required this.onMenu,
  });

  final ItemList list;
  final VoidCallback onOpen;
  final void Function(BuildContext anchor) onMenu;

  String _subtitle() {
    switch (list.category) {
      case SpotCategory.todo:
        final total = list.items.where((i) => i.isTodo).length;
        final done = list.items.where((i) => i.isTodo && i.done).length;
        if (total == 0) return itemsCountLabel(0);
        return tr('Готово $done из $total', '$done of $total done');
      case SpotCategory.wifi:
        final ssid = list.wifiSsid ?? '';
        return ssid.isEmpty ? 'Wi-Fi' : ssid;
      case SpotCategory.note:
        return itemsCountLabel(list.items.length);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTodo = list.category == SpotCategory.todo;
    final hasTodoItems = isTodo && list.items.any((i) => i.isTodo);
    final p = list.progress.clamp(0.0, 1.0).toDouble();

    return Builder(
      builder: (anchor) => SpotCard(
        onTap: onOpen,
        onLongPress: () => onMenu(anchor),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconCircle(listIcon(list), size: 60),
                const Spacer(),
                if (list.isNfcLinked)
                  const Icon(Icons.nfc_rounded,
                      size: 20, color: AppColors.kSuccess),
              ],
            ),
            const Spacer(),
            Text(
              list.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 19,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: AppColors.kText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _subtitle(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.kDim,
                fontFamily:
                    list.category == SpotCategory.wifi ? kMonoFont : null,
              ),
            ),
            if (hasTodoItems) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: p,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
                backgroundColor: AppColors.kSurfaceElevated,
                color: p >= 1 ? AppColors.kSuccess : AppColors.kAccentBright,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Шторка: создание / редактирование списка
// ─────────────────────────────────────────────────────────────────────────────

class _ListEditorSheet extends StatefulWidget {
  const _ListEditorSheet({this.initial});
  final ItemList? initial;

  @override
  State<_ListEditorSheet> createState() => _ListEditorSheetState();
}

class _ListEditorSheetState extends State<_ListEditorSheet> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initial?.name ?? '');
  late final TextEditingController _ssid =
      TextEditingController(text: widget.initial?.wifiSsid ?? '');
  late final TextEditingController _pass =
      TextEditingController(text: widget.initial?.wifiPassword ?? '');

  late SpotCategory _cat = widget.initial?.category ?? SpotCategory.todo;
  late String _icon = widget.initial?.icon ?? defaultIconKey(_cat);

  /// Пользователь сам выбрал иконку — больше не меняем её при смене категории.
  late bool _iconTouched = widget.initial?.icon != null;
  bool _showPass = false;

  bool get _isEdit => widget.initial != null;
  bool get _valid => _name.text.trim().isNotEmpty;

  @override
  void dispose() {
    _name.dispose();
    _ssid.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _setCategory(SpotCategory c) {
    setState(() {
      _cat = c;
      if (!_iconTouched) _icon = defaultIconKey(c);
    });
  }

  void _submit() {
    if (!_valid) return;
    final isWifi = _cat == SpotCategory.wifi;
    Navigator.of(context).pop<ListDraft>((
      name: _name.text.trim(),
      category: _cat,
      ssid: isWifi ? _ssid.text.trim() : null,
      password: isWifi ? _pass.text.trim() : null,
      icon: _icon,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: _isEdit
              ? tr('Изменить', 'Edit list')
              : tr('Новый список', 'New list'),
          actionLabel: _isEdit ? tr('Готово', 'Done') : tr('Создать', 'Add'),
          onAction: _valid ? _submit : null,
        ),
        const SizedBox(height: 24),
        Center(
          child: IconCircle(
            kListIcons[_icon] ?? categoryIcon(_cat),
            size: 120,
            iconSize: 54,
            color: AppColors.kCard,
          ),
        ),
        const SizedBox(height: 24),
        SpotTextField(
          controller: _name,
          hint: tr('Название списка', 'List name'),
          autofocus: !_isEdit,
          large: true,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 20),
        SectionLabel(tr('Категория', 'Category')),
        const SizedBox(height: 10),
        CategorySegments(value: _cat, onChanged: _setCategory),
        if (_cat == SpotCategory.wifi) ...[
          const SizedBox(height: 12),
          SpotTextField(
            controller: _ssid,
            label: tr('Имя сети (SSID)', 'Network name (SSID)'),
            hint: 'MyHome_5G',
            mono: true,
          ),
          const SizedBox(height: 10),
          SpotTextField(
            controller: _pass,
            label: tr('Пароль', 'Password'),
            hint: tr('Пусто — открытая сеть', 'Empty — open network'),
            mono: true,
            obscure: !_showPass,
            suffix: IconButton(
              icon: Icon(
                _showPass
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 20,
                color: AppColors.kDim,
              ),
              onPressed: () => setState(() => _showPass = !_showPass),
            ),
          ),
        ],
        const SizedBox(height: 20),
        SectionLabel(tr('Иконка', 'Icon')),
        const SizedBox(height: 10),
        IconPickerGrid(
          selected: _icon,
          onSelected: (key) => setState(() {
            _icon = key;
            _iconTouched = true;
          }),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Шторка: выбрать список, на который переписать метку
// ─────────────────────────────────────────────────────────────────────────────

class _PickListSheet extends StatelessWidget {
  const _PickListSheet();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(title: tr('Какой список на метку?', 'Which list?')),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.55,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final list in appState.lists) ...[
                _LinkedTagTile(
                  list: list,
                  onTap: () => Navigator.of(context).pop(list),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Шторка: импорт по коду
// ─────────────────────────────────────────────────────────────────────────────

class _ImportSheet extends StatefulWidget {
  const _ImportSheet();

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  final TextEditingController _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text != null && mounted) {
      setState(() => _c.text = text);
    }
  }

  void _submit() {
    final v = _c.text.trim();
    if (v.isEmpty) return;
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: tr('Импорт', 'Import'),
          actionLabel: tr('Добавить', 'Add'),
          onAction: _c.text.trim().isEmpty ? null : _submit,
        ),
        const SizedBox(height: 16),
        Text(
          tr('Вставьте код, который вам прислали через «Поделиться»',
              'Paste a code someone sent you via “Share”'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.kDim),
        ),
        const SizedBox(height: 16),
        SpotTextField(
          controller: _c,
          label: tr('Код списка', 'List code'),
          hint: 'SPOTNOTE_SHARE:…',
          mono: true,
          maxLines: 5,
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        SpotButton(
          label: tr('Вставить из буфера', 'Paste from clipboard'),
          icon: Icons.content_paste_rounded,
          onPressed: _paste,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Шторка: симуляция NFC (для эмулятора)
// ─────────────────────────────────────────────────────────────────────────────

class _NfcSimSheet extends StatefulWidget {
  const _NfcSimSheet();

  @override
  State<_NfcSimSheet> createState() => _NfcSimSheetState();
}

class _NfcSimSheetState extends State<_NfcSimSheet> {
  final TextEditingController _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submitManual() {
    final v = _c.text.trim();
    if (v.isEmpty) {
      setState(() => _error = tr('Введите ссылку spotnote:// или короткий ID',
          'Enter a tag link or short ID'));
      return;
    }
    Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final linked = appState.nfcLinkedLists;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: tr('Симуляция NFC', 'Simulate NFC'),
          cancelLabel: tr('Закрыть', 'Close'),
        ),
        const SizedBox(height: 20),
        Center(
          child: IconCircle(
            Icons.nfc_rounded,
            size: 96,
            color: tint(AppColors.kSuccess, 24),
            iconColor: AppColors.kSuccess,
            borderColor: tint(AppColors.kSuccess, 90),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          tr('Выберите метку — приложение откроет список, как при касании',
              'Pick a tag — the app opens the list as if you tapped it'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.kDim),
        ),
        const SizedBox(height: 20),
        SectionLabel(tr('Привязанные метки', 'Linked tags')),
        const SizedBox(height: 10),
        if (linked.isEmpty)
          SpotCard(
            child: Text(
              tr('Нет списков на метках. Откройте список и нажмите «Записать на NFC».',
                  'No lists on tags yet. Open a list and tap “Write to NFC”.'),
              style: const TextStyle(fontSize: 14, color: AppColors.kDim),
            ),
          )
        else
          for (final list in linked) ...[
            _LinkedTagTile(
              list: list,
              onTap: () => Navigator.of(context).pop(list.spotAddress),
            ),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 16),
        SpotTextField(
          controller: _c,
          label: tr('Или введите ссылку', 'Or enter a link'),
          hint: 'spotnote://list/a101',
          mono: true,
          errorText: _error,
          textInputAction: TextInputAction.go,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _submitManual(),
        ),
        const SizedBox(height: 12),
        SpotButton(
          label: tr('Считать метку', 'Tap tag'),
          icon: Icons.nfc_rounded,
          kind: SpotButtonKind.primary,
          onPressed: _submitManual,
        ),
      ],
    );
  }
}

class _LinkedTagTile extends StatelessWidget {
  const _LinkedTagTile({required this.list, required this.onTap});
  final ItemList list;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SpotCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      onTap: onTap,
      child: Row(
        children: [
          IconCircle(listIcon(list), size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  list.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.kText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  list.spotAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 12,
                    color: AppColors.kDim,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.kDim),
        ],
      ),
    );
  }
}
