import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_colors.dart';
import '../../services/pages_service.dart';
import '../../widgets/app_widgets.dart';
import '../pages/published_page_view.dart';

/// v2: «Новая открытка» — заголовок, текст, фото из галереи.
/// Публикация: фото → бакет `media`, строка → таблица `pages` (format='card'),
/// ссылка `WEB_BASE_URL/p/<slug>` → запись на NFC-метку или QR-код.
/// Гость открывает страницу в браузере на любом телефоне, приложение ему не нужно.
class NewCardScreen extends StatefulWidget {
  const NewCardScreen({super.key});

  @override
  State<NewCardScreen> createState() => _NewCardScreenState();
}

class _NewCardScreenState extends State<NewCardScreen> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _picker = ImagePicker();

  File? _image;
  bool _publishing = false;

  /// Галерея уже открыта: второе нажатие игнорируем
  /// (иначе image_picker падает с «Image picker is already active»).
  bool _picking = false;
  String? _error;
  PublishedPage? _published;

  @override
  void initState() {
    super.initState();
    _titleCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  bool get _canPublish =>
      Env.isConfigured && !_publishing && _titleCtrl.text.trim().isNotEmpty;

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      if (picked == null || !mounted) return;
      setState(() => _image = File(picked.path));
    } on PlatformException catch (e) {
      // Двойное нажатие, которое всё же успело дойти до плагина, — не ошибка.
      if (!mounted || e.code == 'already_active') return;
      showSpotSnack(context, tr('Не удалось открыть галерею: ${e.message}',
          'Could not open gallery: ${e.message}'),
          kind: SpotSnackKind.error);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _publish() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      final card = await PagesService.instance.publishCard(
        title: _titleCtrl.text.trim(),
        body: _bodyCtrl.text.trim(),
        image: _image,
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _published = card);
    } on PagesException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.status == 0
          ? e.message
          : '${e.message} (HTTP ${e.status})');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void _startOver() {
    setState(() {
      _published = null;
      _image = null;
      _error = null;
      _titleCtrl.clear();
      _bodyCtrl.clear();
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
                  ? tr('Новая открытка', 'New card')
                  : tr('Открытка готова', 'Card is ready'),
              subtitle: published == null
                  ? tr('Откроется в браузере на любом телефоне',
                      'Opens in the browser on any phone')
                  : null,
            ),
            const SizedBox(height: 24),
            if (!Env.isConfigured) ...[
              _NotConfigured(missing: Env.missing),
              const SizedBox(height: 20),
            ],
            if (published == null) ..._form() else ..._result(published),
          ],
        ),
      ),
    );
  }

  List<Widget> _form() => [
        SectionLabel(tr('Заголовок', 'Title')),
        const SizedBox(height: 8),
        SpotTextField(
          controller: _titleCtrl,
          hint: tr('Например: С днём рождения, Айбек!',
              'e.g. Happy birthday, Alex!'),
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 20),
        SectionLabel(tr('Текст', 'Message')),
        const SizedBox(height: 8),
        SpotTextField(
          controller: _bodyCtrl,
          hint: tr('Пожелание или пара слов', 'A wish or a few words'),
          maxLines: 6,
        ),
        const SizedBox(height: 20),
        SectionLabel(tr('Фото', 'Photo')),
        const SizedBox(height: 8),
        _PhotoPicker(
          image: _image,
          onPick: _publishing || _picking ? null : _pickImage,
          onRemove: _publishing ? null : () => setState(() => _image = null),
        ),
        if (_error != null) ...[
          const SizedBox(height: 20),
          _ErrorBox(text: _error!),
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

  List<Widget> _result(PublishedPage page) => [
        PublishedPageView(
          page: page,
          title: _titleCtrl.text.trim(),
          image: _image,
          onNew: _startOver,
          newLabel: tr('Новая открытка', 'New card'),
        ),
      ];
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.image, this.onPick, this.onRemove});
  final File? image;
  final VoidCallback? onPick;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final img = image;
    if (img == null) {
      return InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onPick,
        child: Container(
          height: 150,
          decoration: BoxDecoration(
            color: AppColors.kCard,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.kBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_photo_alternate_rounded,
                  size: 36, color: AppColors.kAccent),
              const SizedBox(height: 10),
              Text(tr('Выбрать из галереи', 'Choose from gallery'),
                  style: const TextStyle(fontSize: 15, color: AppColors.kDim)),
            ],
          ),
        ),
      );
    }
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Image.file(img,
              height: 220, width: double.infinity, fit: BoxFit.cover),
        ),
        Positioned(
          top: 10,
          right: 10,
          child: Row(
            children: [
              CircleButton(
                  icon: Icons.photo_library_rounded,
                  tooltip: tr('Другое фото', 'Another photo'),
                  size: 44,
                  onPressed: onPick),
              const SizedBox(width: 8),
              CircleButton(
                  icon: Icons.close_rounded,
                  tooltip: tr('Убрать фото', 'Remove photo'),
                  size: 44,
                  onPressed: onRemove),
            ],
          ),
        ),
      ],
    );
  }
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured({required this.missing});
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    return _ErrorBox(
      text: tr(
        'Сборка без ключей: ${missing.join(', ')}. Соберите приложение с --dart-define-from-file=env.json.',
        'Built without keys: ${missing.join(', ')}. Build with --dart-define-from-file=env.json.',
      ),
      color: AppColors.kWarning,
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.text, this.color = AppColors.kDanger});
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
