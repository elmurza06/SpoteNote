import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_colors.dart';
import '../../services/pages_service.dart';
import '../../widgets/app_widgets.dart';
import '../pages/published_page_view.dart';

/// v2 (M3): «Онлайн-список» — веб-страница со списком, общая для всех.
///
/// Публикация: `rpc/create_list(p_title, p_items, p_allow_guest_edit, p_slug)`
/// → страница `pages(format='list')` + пункты в `list_items` одной транзакцией
/// (контракт B1). Если гостям разрешено, они добавляют и отмечают пункты
/// на сайте, изменения видны всем сразу (F3).
class NewLiveListScreen extends StatefulWidget {
  const NewLiveListScreen({super.key});

  @override
  State<NewLiveListScreen> createState() => _NewLiveListScreenState();
}

class _NewLiveListScreenState extends State<NewLiveListScreen> {
  static const int _maxItems = 200;
  static const int _maxItemLength = 300;

  final _titleCtrl = TextEditingController();
  final _itemCtrl = TextEditingController();
  final _itemFocus = FocusNode();
  final List<String> _items = [];

  bool _guestEdit = true;
  bool _publishing = false;
  String? _error;
  PublishedPage? _published;

  @override
  void initState() {
    super.initState();
    _titleCtrl.addListener(() => setState(() {}));
    _itemCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _itemCtrl.dispose();
    _itemFocus.dispose();
    super.dispose();
  }

  bool get _canPublish =>
      Env.isConfigured && !_publishing && _titleCtrl.text.trim().isNotEmpty;

  /// Enter добавляет пункт и оставляет поле открытым для следующего.
  void _addItem() {
    final text = _itemCtrl.text.trim();
    if (text.isEmpty) return;
    if (_items.length >= _maxItems) {
      showSpotSnack(context, tr('Не больше $_maxItems пунктов', 'Max $_maxItems items'),
          kind: SpotSnackKind.error);
      return;
    }
    setState(() {
      _items.add(text.length > _maxItemLength
          ? text.substring(0, _maxItemLength)
          : text);
      _itemCtrl.clear();
    });
    _itemFocus.requestFocus();
  }

  Future<void> _publish() async {
    // Недописанный пункт в поле тоже уходит в список.
    if (_itemCtrl.text.trim().isNotEmpty) _addItem();
    FocusScope.of(context).unfocus();
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      final page = await PagesService.instance.createList(
        title: _titleCtrl.text.trim(),
        items: _items,
        allowGuestEdit: _guestEdit,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _published = page);
    } on PagesException catch (e) {
      if (!mounted) return;
      setState(() => _error =
          e.status == 0 ? e.message : '${e.message} (HTTP ${e.status})');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void _startOver() {
    setState(() {
      _published = null;
      _error = null;
      _guestEdit = true;
      _items.clear();
      _titleCtrl.clear();
      _itemCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final published = _published;
    return Scaffold(
      backgroundColor: AppColors.kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              kScreenPadding, 8, kScreenPadding, 32),
          children: [
            Row(
              children: [
                CircleButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: tr('Назад', 'Back'),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LargeTitle(
              published == null
                  ? tr('Онлайн-список', 'Live list')
                  : tr('Список готов', 'List is ready'),
              subtitle: published == null
                  ? tr('Откроется в браузере, гости могут дополнять и отмечать',
                      'Opens in the browser; guests can add and check items')
                  : null,
            ),
            const SizedBox(height: 24),
            if (!Env.isConfigured) ...[
              _Banner(
                text: tr(
                    'Сборка без ключей: ${Env.missing.join(', ')}. Соберите с --dart-define-from-file=env.json.',
                    'Built without keys: ${Env.missing.join(', ')}. Build with --dart-define-from-file=env.json.'),
                color: AppColors.kWarning,
              ),
              const SizedBox(height: 20),
            ],
            if (published == null)
              ..._form()
            else
              PublishedPageView(
                page: published,
                title: _titleCtrl.text.trim(),
                preview: _ListPreview(
                  title: _titleCtrl.text.trim(),
                  items: _items,
                  guestEdit: _guestEdit,
                ),
                onNew: _startOver,
                newLabel: tr('Новый список', 'New list'),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _form() => [
        SectionLabel(tr('Название', 'Title')),
        const SizedBox(height: 8),
        SpotTextField(
          controller: _titleCtrl,
          hint: tr('Например: Покупки на вечеринку', 'e.g. Party shopping'),
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _itemFocus.requestFocus(),
        ),
        const SizedBox(height: 20),
        SectionLabel('${tr('Пункты', 'Items')} · ${_items.length}'),
        const SizedBox(height: 8),
        for (var i = 0; i < _items.length; i++) ...[
          _ItemRow(
            text: _items[i],
            onRemove: _publishing ? null : () => setState(() => _items.removeAt(i)),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _itemCtrl,
                focusNode: _itemFocus,
                maxLength: _maxItemLength,
                textInputAction: TextInputAction.done,
                // onEditingComplete без снятия фокуса: клавиатура остаётся,
                // можно сразу печатать следующий пункт.
                onEditingComplete: _addItem,
                style: const TextStyle(fontSize: 16, color: AppColors.kText),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: tr('Новый пункт — Enter, чтобы добавить',
                      'New item — press Enter to add'),
                  hintStyle: const TextStyle(color: AppColors.kDim),
                  filled: true,
                  fillColor: AppColors.kCard,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 16),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kFieldRadius),
                    borderSide: const BorderSide(color: AppColors.kBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kFieldRadius),
                    borderSide: const BorderSide(color: AppColors.kDim),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            CircleButton(
              icon: Icons.add_rounded,
              tooltip: tr('Добавить пункт', 'Add item'),
              onPressed: _itemCtrl.text.trim().isEmpty ? null : _addItem,
            ),
          ],
        ),
        const SizedBox(height: 20),
        SpotCard(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Гости могут добавлять и отмечать', 'Guests can add and check'),
                        style: const TextStyle(
                            fontSize: 16, color: AppColors.kText)),
                    const SizedBox(height: 2),
                    Text(
                      _guestEdit
                          ? tr('Любой, кто откроет ссылку, сможет менять список',
                              'Anyone with the link can change the list')
                          : tr('Гости только смотрят. Менять потом нельзя — даже вам (пока нет входа)',
                              'Guests can only view. It can’t be changed later, even by you (no sign-in yet)'),
                      style:
                          const TextStyle(fontSize: 13, color: AppColors.kDim),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _guestEdit,
                activeThumbColor: AppColors.kBg,
                activeTrackColor: AppColors.kAccentBright,
                onChanged: _publishing
                    ? null
                    : (v) => setState(() => _guestEdit = v),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          _Banner(text: _error!, color: AppColors.kDanger),
        ],
        const SizedBox(height: 28),
        SpotButton(
          label: _publishing
              ? tr('Публикую…', 'Publishing…')
              : tr('Опубликовать', 'Publish'),
          icon: Icons.cloud_upload_rounded,
          kind: SpotButtonKind.primary,
          onPressed: _canPublish ? _publish : null,
        ),
        if (_publishing) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(
            minHeight: 3,
            color: AppColors.kSuccess,
            backgroundColor: AppColors.kCard,
          ),
        ],
      ];
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.text, this.onRemove});
  final String text;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SpotCard(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      radius: kFieldRadius,
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: AppColors.kDim, width: 1.6),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 16, color: AppColors.kText)),
          ),
          IconButton(
            tooltip: tr('Убрать', 'Remove'),
            icon: const Icon(Icons.close_rounded,
                size: 20, color: AppColors.kDim),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

/// Превью опубликованного списка.
class _ListPreview extends StatelessWidget {
  const _ListPreview(
      {required this.title, required this.items, required this.guestEdit});
  final String title;
  final List<String> items;
  final bool guestEdit;

  @override
  Widget build(BuildContext context) {
    final shown = items.take(5).toList();
    return SpotCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconCircle(Icons.checklist_rounded, size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.kText)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final i in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('•  $i',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, color: AppColors.kText)),
            ),
          if (items.length > shown.length)
            Text(tr('и ещё ${items.length - shown.length}', 'and ${items.length - shown.length} more'),
                style: const TextStyle(fontSize: 14, color: AppColors.kDim)),
          if (items.isEmpty)
            Text(tr('Пока пусто — гости добавят', 'Empty for now — guests will add'),
                style: const TextStyle(fontSize: 14, color: AppColors.kDim)),
          const SizedBox(height: 8),
          Text(
            guestEdit
                ? tr('Гости могут добавлять и отмечать', 'Guests can add and check')
                : tr('Только просмотр', 'View only'),
            style: const TextStyle(fontSize: 13, color: AppColors.kDim),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 14, color: AppColors.kText)),
          ),
        ],
      ),
    );
  }
}
