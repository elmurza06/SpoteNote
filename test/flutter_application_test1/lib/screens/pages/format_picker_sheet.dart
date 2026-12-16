import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../models/page_format.dart';
import '../../widgets/app_widgets.dart';

String formatTitle(PageFormat f) => switch (f) {
      PageFormat.card => tr('Открытка', 'Card'),
      PageFormat.wifi => 'Wi-Fi',
      PageFormat.list => tr('Онлайн-список', 'Live list'),
    };

String formatSubtitle(PageFormat f) => switch (f) {
      PageFormat.card =>
        tr('Фото, заголовок и пожелание', 'Photo, title and a wish'),
      PageFormat.wifi => tr('Гость подключается касанием или по QR',
          'Guests join by tap or QR'),
      PageFormat.list => tr('Гости видят и отмечают пункты',
          'Guests see and check items'),
    };

/// Шторка «Новая страница»: выбор формата. Возвращает выбранный формат.
Future<PageFormat?> showFormatPicker(BuildContext context) {
  return showSpotSheet<PageFormat>(
    context,
    builder: (_) => const _FormatPickerSheet(),
  );
}

class _FormatPickerSheet extends StatelessWidget {
  const _FormatPickerSheet();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(title: tr('Новая страница', 'New page')),
        const SizedBox(height: 8),
        Text(
          tr('Страница откроется в браузере на любом телефоне — по метке или QR.',
              'The page opens in any phone browser — via tag or QR.'),
          style: const TextStyle(fontSize: 14, color: AppColors.kDim),
        ),
        const SizedBox(height: 16),
        for (final f in PageFormat.values) ...[
          _FormatTile(format: f),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _FormatTile extends StatelessWidget {
  const _FormatTile({required this.format});
  final PageFormat format;

  @override
  Widget build(BuildContext context) {
    final enabled = format.available;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: SpotCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        onTap: enabled ? () => Navigator.of(context).pop(format) : null,
        child: Row(
          children: [
            IconCircle(format.icon, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(formatTitle(format),
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.kText)),
                  const SizedBox(height: 2),
                  Text(formatSubtitle(format),
                      style:
                          const TextStyle(fontSize: 14, color: AppColors.kDim)),
                ],
              ),
            ),
            if (enabled)
              const Icon(Icons.chevron_right_rounded, color: AppColors.kDim)
            else
              Text(tr('скоро', 'soon'),
                  style: const TextStyle(fontSize: 13, color: AppColors.kDim)),
          ],
        ),
      ),
    );
  }
}
