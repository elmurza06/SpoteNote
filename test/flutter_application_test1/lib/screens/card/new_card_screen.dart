import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/config/env.dart';
import '../../core/constants/app_colors.dart';
import '../../services/pages_service.dart';
import '../../widgets/app_widgets.dart';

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
  String? _error;
  PublishedCard? _published;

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
      if (!mounted) return;
      showSpotSnack(context, tr('Не удалось открыть галерею: ${e.message}',
          'Could not open gallery: ${e.message}'),
          kind: SpotSnackKind.error);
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

  Future<void> _writeTag() async {
    final card = _published;
    if (card == null) return;
    final label = await showNfcWriteSheet(context, address: card.url);
    if (label == null || !mounted) return;
    showSpotSnack(
      context,
      tr('Метка записана — приложите любой телефон',
          'Tag written — tap it with any phone'),
      kind: SpotSnackKind.success,
      icon: Icons.nfc_rounded,
    );
  }

  Future<void> _showQr() async {
    final card = _published;
    if (card == null) return;
    await showSpotSheet<void>(
      context,
      builder: (_) => _QrSheet(url: card.url),
    );
  }

  Future<void> _copyLink() async {
    final card = _published;
    if (card == null) return;
    await Clipboard.setData(ClipboardData(text: card.url));
    if (!mounted) return;
    showSpotSnack(context, tr('Ссылка скопирована', 'Link copied'),
        kind: SpotSnackKind.success);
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
          onPick: _publishing ? null : _pickImage,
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

  List<Widget> _result(PublishedCard card) => [
        if (_image != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.file(_image!, height: 220, fit: BoxFit.cover),
          ),
        if (_image != null) const SizedBox(height: 16),
        Text(
          _titleCtrl.text.trim(),
          style: const TextStyle(
              fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.kText),
        ),
        const SizedBox(height: 20),
        SectionLabel(tr('Ссылка на страницу', 'Page link')),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _copyLink,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.kCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.kBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    card.url,
                    style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 14,
                        color: AppColors.kText),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.copy_rounded,
                    size: 18, color: AppColors.kDim),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        SpotButton(
          label: tr('Записать на метку', 'Write to tag'),
          icon: Icons.nfc_rounded,
          kind: SpotButtonKind.primary,
          onPressed: _writeTag,
        ),
        const SizedBox(height: 12),
        SpotButton(
          label: tr('Показать QR', 'Show QR'),
          icon: Icons.qr_code_2_rounded,
          onPressed: _showQr,
        ),
        const SizedBox(height: 12),
        SpotButton(
          label: tr('Новая открытка', 'New card'),
          icon: Icons.add_rounded,
          onPressed: _startOver,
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

class _QrSheet extends StatelessWidget {
  const _QrSheet({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            title: tr('QR-код открытки', 'Card QR code'),
            cancelLabel: tr('Закрыть', 'Close'),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAF7),
              borderRadius: BorderRadius.circular(24),
            ),
            child: QrImageView(
              data: url,
              version: QrVersions.auto,
              size: 260,
              backgroundColor: const Color(0xFFFAFAF7),
              errorCorrectionLevel: QrErrorCorrectLevel.M,
              semanticsLabel: url,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr('Наведите камеру любого телефона — откроется открытка',
                'Point any phone camera here to open the card'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.kDim),
          ),
          const SizedBox(height: 8),
          SelectableText(url,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'monospace', fontSize: 13, color: AppColors.kText)),
        ],
      ),
    );
  }
}
