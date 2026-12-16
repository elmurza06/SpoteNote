import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/constants/app_colors.dart';
import '../../services/pages_service.dart';
import '../../widgets/app_widgets.dart';

/// Записывает метку и возвращает её подпись (или null, если отменили).
typedef TagWriter = Future<String?> Function(BuildContext context);

/// Общий экран «после публикации» для всех форматов:
/// ссылка `WEB_BASE_URL/p/<slug>` → «Записать на метку» · «Показать QR» · «Ещё одну».
/// Формат может подменить запись метки ([writeTag]) — например, Wi-Fi пишет
/// Wi-Fi-запись + ссылку (M2). По умолчанию на метку пишется только ссылка.
class PublishedPageView extends StatelessWidget {
  const PublishedPageView({
    super.key,
    required this.page,
    required this.title,
    required this.onNew,
    this.image,
    this.preview,
    this.writeTag,
    this.newLabel,
  });

  final PublishedPage page;
  final String title;
  final VoidCallback onNew;
  final File? image;

  /// Своя карточка-превью формата (вместо фото + заголовка).
  final Widget? preview;
  final TagWriter? writeTag;
  final String? newLabel;

  Future<void> _write(BuildContext context) async {
    final label = await (writeTag?.call(context) ??
        showNfcWriteSheet(context, address: page.url));
    if (label == null || !context.mounted) return;
    showSpotSnack(
      context,
      tr('Метка записана — приложите любой телефон',
          'Tag written — tap it with any phone'),
      kind: SpotSnackKind.success,
      icon: Icons.nfc_rounded,
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: page.url));
    if (!context.mounted) return;
    showSpotSnack(context, tr('Ссылка скопирована', 'Link copied'),
        kind: SpotSnackKind.success);
  }

  @override
  Widget build(BuildContext context) {
    final img = image;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (preview != null) ...[
          preview!,
        ] else ...[
          if (img != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.file(img, height: 220, fit: BoxFit.cover),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            title,
            style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.kText),
          ),
        ],
        const SizedBox(height: 20),
        SectionLabel(tr('Ссылка на страницу', 'Page link')),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _copy(context),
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
                    page.url,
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
          onPressed: () => _write(context),
        ),
        const SizedBox(height: 12),
        SpotButton(
          label: tr('Показать QR', 'Show QR'),
          icon: Icons.qr_code_2_rounded,
          onPressed: () => showSpotSheet<void>(
            context,
            builder: (_) => QrSheet(url: page.url),
          ),
        ),
        const SizedBox(height: 12),
        SpotButton(
          label: newLabel ?? tr('Создать ещё', 'Create another'),
          icon: Icons.add_rounded,
          onPressed: onNew,
        ),
      ],
    );
  }
}

/// Шторка с QR-кодом ссылки (камера любого телефона открывает страницу).
class QrSheet extends StatelessWidget {
  const QrSheet({super.key, required this.url, this.title});
  final String url;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            title: title ?? tr('QR-код страницы', 'Page QR code'),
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
            tr('Наведите камеру любого телефона — откроется страница',
                'Point any phone camera here to open the page'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.kDim),
          ),
          const SizedBox(height: 8),
          SelectableText(url,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  color: AppColors.kText)),
        ],
      ),
    );
  }
}
