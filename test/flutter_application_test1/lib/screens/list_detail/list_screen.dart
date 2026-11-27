import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../models/item_model.dart';
import '../../providers/app_state.dart';
import '../../widgets/app_widgets.dart';
import '../home/home_screen.dart' show showListEditorSheet;

String _s(Object? v) => v == null ? '' : v.toString();

/// Алиас для обратной совместимости
typedef ListPage = ListScreen;

class ListScreen extends StatelessWidget {
  const ListScreen({super.key, required this.list});

  final ItemList list;

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> _addItem(BuildContext context) async {
    final text = await showTextInputSheet(
      context,
      title: tr('Новый пункт', 'New item'),
      hint: tr('Что нужно сделать?', 'What needs doing?'),
      confirmLabel: tr('Добавить', 'Add'),
    );
    if (text != null) appState.addItem(list.id, text);
  }

  Future<void> _editList(BuildContext context) async {
    final result = await showListEditorSheet(context, initial: list);
    if (result == null) return;
    appState.renameList(
      list.id,
      result.name,
      category: result.category,
      wifiSsid: result.ssid,
      wifiPassword: result.password,
      icon: result.icon,
    );
  }

  Future<void> _deleteList(BuildContext context) async {
    final ok = await showConfirmSheet(
      context,
      title: tr('Удалить «${list.name}»?', 'Delete “${list.name}”?'),
      message: tr(
          'Список удалится с телефона. Метка останется, но открывать будет нечего.',
          'The list is removed from this phone. The tag stays but will open nothing.'),
      confirmLabel: tr('Удалить', 'Delete'),
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    appState.deleteList(list.id);
    showSpotSnackOn(messenger, tr('Список удалён', 'List deleted'));
  }

  Future<void> _showMenu(BuildContext anchor) async {
    final action = await showSpotMenu<String>(
      anchor,
      items: [
        SpotMenuItem(
          value: 'edit',
          label: tr('Изменить', 'Edit'),
          subtitle: tr('Название, иконка, категория', 'Name, icon, category'),
          icon: Icons.edit_rounded,
        ),
        SpotMenuItem(
          value: 'share',
          label: tr('Поделиться', 'Share'),
          icon: Icons.ios_share_rounded,
        ),
        if (list.isNfcLinked)
          SpotMenuItem(
            value: 'unlink',
            label: tr('Отвязать NFC', 'Unlink NFC'),
            icon: Icons.link_off_rounded,
          ),
        SpotMenuItem(
          value: 'delete',
          label: tr('Удалить список', 'Delete list'),
          icon: Icons.delete_rounded,
          destructive: true,
        ),
      ],
    );
    if (!anchor.mounted) return;
    switch (action) {
      case 'edit':
        await _editList(anchor);
      case 'share':
        await showShareSheet(anchor,
            code: list.exportShareCode(), title: list.name);
      case 'unlink':
        await _unlinkNfc(anchor, list);
      case 'delete':
        await _deleteList(anchor);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final items = list.items;
        final bottomInset = MediaQuery.paddingOf(context).bottom;
        final isTodo = list.category == SpotCategory.todo;
        final todoItems = items.where((i) => i.isTodo).toList();
        final doneCount = todoItems.where((i) => i.done).length;

        return Scaffold(
          backgroundColor: AppColors.kBg,
          body: SafeArea(
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  kScreenPadding, 8, kScreenPadding, 40 + bottomInset),
              children: [
                // Шапка: назад · + · …
                Row(
                  children: [
                    CircleButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: tr('Назад', 'Back'),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    CircleButton(
                      icon: Icons.add_rounded,
                      tooltip: tr('Новый пункт', 'New item'),
                      onPressed: () => _addItem(context),
                    ),
                    const SizedBox(width: 12),
                    Builder(
                      builder: (btn) => CircleButton(
                        icon: Icons.more_horiz_rounded,
                        tooltip: tr('Ещё', 'More'),
                        onPressed: () => _showMenu(btn),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                LargeTitle(list.name),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(listIcon(list), size: 18, color: AppColors.kDim),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${categoryLabel(list.category)} · ${itemsCountLabel(items.length)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, color: AppColors.kDim),
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (list.isNfcLinked) const NfcStatusBadge(long: true),
                  ],
                ),
                const SizedBox(height: 20),
                _NfcCard(list: list),
                if (list.category == SpotCategory.wifi) ...[
                  const SizedBox(height: 14),
                  _WifiCard(list: list),
                ],
                const SizedBox(height: 28),
                SectionLabel(
                  isTodo && todoItems.isNotEmpty
                      ? '${tr('Пункты', 'Items')} · $doneCount/${todoItems.length}'
                      : '${tr('Пункты', 'Items')} · ${items.length}',
                  trailing: GestureDetector(
                    onTap: () => _addItem(context),
                    child: Text(
                      tr('+ Добавить', '+ Add'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.kAccentBright,
                      ),
                    ),
                  ),
                ),
                if (isTodo && todoItems.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: list.progress.clamp(0.0, 1.0).toDouble(),
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                    backgroundColor: AppColors.kSurfaceElevated,
                    color: list.progress >= 1
                        ? AppColors.kSuccess
                        : AppColors.kAccentBright,
                  ),
                ],
                const SizedBox(height: 12),
                if (items.isEmpty)
                  EmptyState(
                    icon: Icons.playlist_add_rounded,
                    title: tr('Пусто', 'Empty'),
                    subtitle: tr('Нажмите «+», чтобы добавить первый пункт',
                        'Tap “+” to add the first item'),
                  )
                else
                  for (final item in items)
                    _ItemTile(
                      key: ValueKey('item_${item.id}'),
                      list: list,
                      item: item,
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NFC: запись и отвязка
// ─────────────────────────────────────────────────────────────────────────────

Future<void> _writeNfc(BuildContext context, ItemList list) async {
  final messenger = ScaffoldMessenger.of(context);
  final label = await showNfcWriteSheet(context, address: list.spotAddress);
  if (label == null) return;
  appState.bindNfcTag(list.id, label);
  showSpotSnackOn(
    messenger,
    tr('Метка записана: $label', 'Tag written: $label'),
    kind: SpotSnackKind.success,
    icon: Icons.nfc_rounded,
  );
}

Future<void> _unlinkNfc(BuildContext context, ItemList list) async {
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showConfirmSheet(
    context,
    title: tr('Отвязать NFC-метку?', 'Unlink NFC tag?'),
    message: tr(
        'Список останется в приложении. Чтобы метка указывала на другой список, просто перезапишите её.',
        'The list stays in the app. To point the tag at another list, just rewrite it.'),
    confirmLabel: tr('Отвязать', 'Unlink'),
    destructive: true,
  );
  if (!ok) return;
  appState.unbindNfcTag(list.id);
  showSpotSnackOn(messenger, tr('NFC-метка отвязана', 'NFC tag unlinked'));
}

// ─────────────────────────────────────────────────────────────────────────────
// Карточка: ссылка на метке + кнопки NFC / Поделиться
// ─────────────────────────────────────────────────────────────────────────────

class _NfcCard extends StatelessWidget {
  const _NfcCard({required this.list});
  final ItemList list;

  Future<void> _copyAddress(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: list.spotAddress));
    if (!context.mounted) return;
    showSpotSnack(context, tr('Ссылка скопирована', 'Link copied'),
        kind: SpotSnackKind.success);
  }

  @override
  Widget build(BuildContext context) {
    final tag = _s(list.nfcTagLabel);

    return SpotCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionLabel(tr('Ссылка на метке', 'Tag link')),
          const SizedBox(height: 10),
          Material(
            color: AppColors.kSurfaceElevated,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _copyAddress(context),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        list.spotAddress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: kMonoFont,
                          fontSize: 14,
                          color: AppColors.kText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.copy_rounded,
                        size: 16, color: AppColors.kDim),
                    const SizedBox(width: 4),
                    Text(
                      tr('Копировать', 'Copy'),
                      style:
                          const TextStyle(fontSize: 13, color: AppColors.kDim),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (list.isNfcLinked && tag.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${tr('Метка', 'Tag')}: $tag',
              style: const TextStyle(
                fontFamily: kMonoFont,
                fontSize: 12,
                color: AppColors.kDim,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SpotButton(
                  label: list.isNfcLinked
                      ? tr('Переписать', 'Rewrite')
                      : tr('Записать на NFC', 'Write to NFC'),
                  icon: Icons.nfc_rounded,
                  kind: list.isNfcLinked
                      ? SpotButtonKind.secondary
                      : SpotButtonKind.primary,
                  onPressed: () => _writeNfc(context, list),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SpotButton(
                  label: tr('Поделиться', 'Share'),
                  icon: Icons.ios_share_rounded,
                  onPressed: () => showShareSheet(
                    context,
                    code: list.exportShareCode(),
                    title: list.name,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Карточка Wi-Fi
// ─────────────────────────────────────────────────────────────────────────────

class _WifiCard extends StatefulWidget {
  const _WifiCard({required this.list});
  final ItemList list;

  @override
  State<_WifiCard> createState() => _WifiCardState();
}

class _WifiCardState extends State<_WifiCard> {
  bool _visible = false;

  Future<void> _copy(String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    showSpotSnack(context, message, kind: SpotSnackKind.success);
  }

  Future<void> _editWifi() async {
    final result = await showSpotSheet<(String, String)>(
      context,
      builder: (_) => _WifiEditSheet(
        ssid: _s(widget.list.wifiSsid),
        password: _s(widget.list.wifiPassword),
      ),
    );
    if (result != null && mounted) {
      appState.updateWifiCredentials(
        widget.list.id,
        ssid: result.$1,
        password: result.$2,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ssid = _s(widget.list.wifiSsid);
    final pw = _s(widget.list.wifiPassword);
    final hasPw = pw.isNotEmpty;
    final masked = '•' * (pw.length < 8 ? 8 : pw.length);

    return SpotCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconCircle(Icons.wifi_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tr('Данные сети Wi-Fi', 'Wi-Fi details'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.kText,
                  ),
                ),
              ),
              PillButton(label: tr('Изменить', 'Edit'), onPressed: _editWifi),
            ],
          ),
          const SizedBox(height: 14),
          _WifiField(
            label: tr('Имя сети (SSID)', 'Network name (SSID)'),
            value: ssid.isEmpty ? '—' : ssid,
            trailing: [
              if (ssid.isNotEmpty)
                _MiniIcon(
                  icon: Icons.copy_rounded,
                  tooltip: tr('Копировать', 'Copy'),
                  onTap: () => _copy(ssid, tr('Имя сети скопировано', 'Network name copied')),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _WifiField(
            label: tr('Пароль', 'Password'),
            value: !hasPw
                ? tr('Открытая сеть', 'Open network')
                : (_visible ? pw : masked),
            trailing: [
              if (hasPw) ...[
                _MiniIcon(
                  icon: _visible
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  tooltip: _visible ? tr('Скрыть', 'Hide') : tr('Показать', 'Show'),
                  onTap: () => setState(() => _visible = !_visible),
                ),
                _MiniIcon(
                  icon: Icons.copy_rounded,
                  tooltip: tr('Копировать', 'Copy'),
                  onTap: () => _copy(pw, tr('Пароль скопирован', 'Password copied')),
                ),
              ],
            ],
          ),
          if (hasPw) ...[
            const SizedBox(height: 14),
            SpotButton(
              label: tr('Скопировать пароль', 'Copy password'),
              icon: Icons.key_rounded,
              kind: SpotButtonKind.primary,
              onPressed: () =>
                  _copy(pw, tr('Пароль скопирован', 'Password copied')),
            ),
          ],
        ],
      ),
    );
  }
}

class _WifiField extends StatelessWidget {
  const _WifiField({
    required this.label,
    required this.value,
    this.trailing = const [],
  });

  final String label;
  final String value;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.kSurfaceElevated,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                    color: AppColors.kDim,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.kText,
                  ),
                ),
              ],
            ),
          ),
          ...trailing,
        ],
      ),
    );
  }
}

class _MiniIcon extends StatelessWidget {
  const _MiniIcon({required this.icon, required this.onTap, this.tooltip});
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 20, color: AppColors.kDim),
      onPressed: onTap,
    );
  }
}

class _WifiEditSheet extends StatefulWidget {
  const _WifiEditSheet({required this.ssid, required this.password});
  final String ssid;
  final String password;

  @override
  State<_WifiEditSheet> createState() => _WifiEditSheetState();
}

class _WifiEditSheetState extends State<_WifiEditSheet> {
  late final TextEditingController _ssid =
      TextEditingController(text: widget.ssid);
  late final TextEditingController _pass =
      TextEditingController(text: widget.password);
  bool _show = false;

  @override
  void dispose() {
    _ssid.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(
          title: 'Wi-Fi',
          actionLabel: tr('Готово', 'Done'),
          onAction: () => Navigator.of(context)
              .pop((_ssid.text.trim(), _pass.text.trim())),
        ),
        const SizedBox(height: 20),
        SpotTextField(
          controller: _ssid,
          label: tr('Имя сети (SSID)', 'Network name (SSID)'),
          hint: 'MyHome_5G',
          mono: true,
          autofocus: true,
        ),
        const SizedBox(height: 10),
        SpotTextField(
          controller: _pass,
          label: tr('Пароль', 'Password'),
          hint: tr('Пусто — открытая сеть', 'Empty — open network'),
          mono: true,
          obscure: !_show,
          suffix: IconButton(
            icon: Icon(
              _show ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: 20,
              color: AppColors.kDim,
            ),
            onPressed: () => setState(() => _show = !_show),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Пункт списка
// ─────────────────────────────────────────────────────────────────────────────

class _ItemTile extends StatelessWidget {
  const _ItemTile({super.key, required this.list, required this.item});

  final ItemList list;
  final Item item;

  Future<void> _edit(BuildContext context) async {
    final text = await showTextInputSheet(
      context,
      title: tr('Изменить пункт', 'Edit item'),
      hint: tr('Текст пункта', 'Item text'),
      initial: item.text,
      confirmLabel: tr('Готово', 'Done'),
    );
    if (text != null) appState.editItem(list.id, item.id, text);
  }

  Future<void> _menu(BuildContext anchor) async {
    final action = await showSpotMenu<String>(
      anchor,
      items: [
        SpotMenuItem(
          value: 'edit',
          label: tr('Изменить', 'Edit'),
          icon: Icons.edit_rounded,
        ),
        SpotMenuItem(
          value: 'delete',
          label: tr('Удалить', 'Delete'),
          icon: Icons.delete_rounded,
          destructive: true,
        ),
      ],
    );
    if (!anchor.mounted) return;
    if (action == 'edit') {
      await _edit(anchor);
    } else if (action == 'delete') {
      appState.deleteItem(list.id, item.id);
      showSpotSnack(anchor, tr('Пункт удалён', 'Item deleted'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = item.isTodo && item.done;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('dismiss_${item.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: AppColors.kDanger,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.delete_rounded,
              color: AppColors.kAccentBright, size: 24),
        ),
        onDismissed: (_) {
          appState.deleteItem(list.id, item.id);
          showSpotSnack(context, tr('Пункт удалён', 'Item deleted'));
        },
        child: Builder(
          builder: (anchor) => SpotCard(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            onTap: item.isTodo
                ? () {
                    HapticFeedback.lightImpact();
                    appState.toggleItem(list.id, item.id);
                  }
                : () => _edit(context),
            onLongPress: () => _menu(anchor),
            child: Row(
              children: [
                item.isTodo
                    ? _CheckMark(done: item.done)
                    : Container(
                        width: 24,
                        alignment: Alignment.center,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: AppColors.kDim,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 160),
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.3,
                        fontWeight: FontWeight.w500,
                        color: done ? AppColors.kDim : AppColors.kText,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.kDim,
                      ),
                      child: Text(item.text),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr('Действия', 'Actions'),
                  icon: const Icon(Icons.more_horiz_rounded,
                      size: 20, color: AppColors.kDim),
                  onPressed: () => _menu(anchor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckMark extends StatelessWidget {
  const _CheckMark({required this.done});
  final bool done;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: done ? AppColors.kAccentBright : Colors.transparent,
        border: Border.all(
          color: done ? AppColors.kAccentBright : AppColors.kDim,
          width: 1.6,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 17, color: AppColors.kBg)
          : null,
    );
  }
}
